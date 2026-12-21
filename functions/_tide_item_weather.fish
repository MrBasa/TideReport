## TideReport :: Weather Prompt Item
##
## This is the main function that Tide calls to display the weather.

function _tide_item_weather --description "Displays weather, fetches asynchronously from JSON"
    if not functions -q _tide_report_handle_async_weather
        source (status dirname)/_tide_report_handle_async_weather.fish
    end
    set -l item_name "weather"
    set -l cache_file "$HOME/.cache/tide-report/weather.json"
    set -l refresh_seconds 300
    set -q tide_report_weather_refresh_seconds; and set refresh_seconds $tide_report_weather_refresh_seconds
    set -l expire_seconds 900
    set -q tide_report_weather_expire_seconds; and set expire_seconds $tide_report_weather_expire_seconds
    set -l unavailable_text "🌦️…"
    set -q tide_report_weather_unavailable_text; and set unavailable_text $tide_report_weather_unavailable_text
    set -l unavailable_color red
    set -q tide_report_weather_unavailable_color; and set unavailable_color $tide_report_weather_unavailable_color
    set -l timeout_ms 6000
    set -q tide_report_service_timeout_millis; and set timeout_ms $tide_report_service_timeout_millis
    set -l timeout_sec (math --scale=0 "$timeout_ms / 1000")

    # 0 if cache is valid, 1 if not
    if _tide_report_handle_async_weather \
        $item_name \
        $cache_file \
        $refresh_seconds \
        $expire_seconds \
        $unavailable_text \
        $unavailable_color \
        $timeout_sec

        # Cache is valid, parse and print
        __tide_report_parse_weather "$cache_file"
    end
end

## --- Render: display inputs → formatted string (no I/O). Uses tide_report_weather_format and symbol color from globals. ---
function __tide_report_render_weather --description "Render weather segment from format placeholder values" --argument-names temp_str feels_like_str cond_emoji cond_text wind_str wind_arrow humidity_str uv_str sunrise_str sunset_str format_override
    set -q temp_str || set temp_str ""
    set -q feels_like_str || set feels_like_str ""
    set -q cond_emoji || set cond_emoji ""
    set -q cond_text || set cond_text ""
    set -q wind_str || set wind_str ""
    set -q wind_arrow || set wind_arrow ""
    set -q humidity_str || set humidity_str ""
    set -q uv_str || set uv_str ""
    set -q sunrise_str || set sunrise_str ""
    set -q sunset_str || set sunset_str ""

    ## --- Build the final output string ---
    # Normalize to a single string so replacements always run on one value (handles format set as multiple elements).
    set -l fmt_src "%c %t %d%w"
    set -q tide_report_weather_format; and set fmt_src $tide_report_weather_format
    if set -q format_override[1]; and test -n "$format_override"
        set fmt_src $format_override
    end
    set -l output (string join ' ' $fmt_src)
    set -l pairs '%t' $temp_str '%C' $cond_text '%c' $cond_emoji '%w' $wind_str '%h' $humidity_str '%f' $feels_like_str '%u' $uv_str '%S' $sunrise_str '%s' $sunset_str
    set -l n (count $pairs)
    for i in (seq 1 2 $n)
        set -l j (math $i + 1)
        set output (string replace -a -- $pairs[$i] $pairs[$j] $output)
    end

    # Colorize %d wind arrow directly with Option A high-contrast ANSI color.
    set -l wind_rendered "$wind_arrow"
    if test -n "$wind_arrow"
        set -l wind_color F1FA8C
        set -q tide_report_weather_wind_color; and set wind_color $tide_report_weather_wind_color
        set -l text_color normal
        set -q tide_weather_color; and set text_color $tide_weather_color
        set -l c_wind (set_color $wind_color)
        set -l c_text (set_color $text_color)
        set wind_rendered "$c_wind$wind_arrow$c_text"
    end
    set output (string replace -a -- '%d' "$wind_rendered" "$output")
    echo "$output"
end

## --- Parser Function (reads sidecar weather.json.fields with zero forks, falls back to jq) ---
function __tide_report_parse_weather --description "Parse normalized weather.json and build formatted prompt string" --argument-names cache_file
    set -l tc ""
    set -l tf ""
    set -l fc ""
    set -l ff ""
    set -l code ""
    set -l wk ""
    set -l wm ""
    set -l wind_dir ""
    set -l humidity ""
    set -l uv_index ""
    set -l sunrise_utc ""
    set -l sunset_utc ""
    set -l cond_text ""

    set -l fields_file "$cache_file.fields"
    set -l used_sidecar false
    if test -f "$fields_file"; and test -f "$cache_file"
        set -l f_mtime (path mtime -- "$fields_file" 2>/dev/null)
        set -l c_mtime (path mtime -- "$cache_file" 2>/dev/null)
        if string match -qr '^[0-9]+$' -- "$f_mtime"; and string match -qr '^[0-9]+$' -- "$c_mtime"; and test "$f_mtime" -ge "$c_mtime"
            read -d \t tc tf fc ff code wk wm wind_dir humidity uv_index sunrise_utc sunset_utc cond_text <? "$fields_file" 2>/dev/null
            test -n "$tc"; and set used_sidecar true
        end
    end

    if not $used_sidecar
        set -l jq_line (jq -r '[(.temp_c // ""), (.temp_f // ""), (.feels_like_c // ""), (.feels_like_f // ""), (.condition_code // ""), (.wind_speed_kmh // ""), (.wind_speed_mph // ""), (.wind_dir_16 // ""), (.humidity // ""), (.uv_index // ""), (.sunrise_utc // ""), (.sunset_utc // ""), ((.condition_text // "") | gsub("[\t\r\n]+"; " "))] | map(tostring) | join("\t")' "$cache_file" 2>/dev/null)
        if test -n "$jq_line"
            printf '%s\n' "$jq_line" | read -d \t tc tf fc ff code wk wm wind_dir humidity uv_index sunrise_utc sunset_utc cond_text
        end
        if test -n "$tc"; and string match -q "$HOME/.cache/*" "$cache_file"
            if not functions -q __tide_report_write_weather_fields_sidecar
                source (status dirname)/_tide_report_weather_helpers.fish
            end
            __tide_report_write_weather_fields_sidecar "$cache_file" "$tc" "$tf" "$fc" "$ff" "$code" "$wk" "$wm" "$wind_dir" "$humidity" "$uv_index" "$sunrise_utc" "$sunset_utc" "$cond_text"
        end
    end

    set -l temp "$tc"
    set -l feels_like "$fc"
    set -l wind "$wk"
    set -l wind_unit "km/h"
    if set -q tide_report_units; and test "$tide_report_units" = "u" # USCS
        set temp "$tf"
        set feels_like "$ff"
        set wind "$wm"
        set wind_unit "mph"
    end

    if test -z "$temp"
        set -l unavail_color red
        set -q tide_report_weather_unavailable_color; and set unavail_color $tide_report_weather_unavailable_color
        set -l unavail_text "🌦️…"
        set -q tide_report_weather_unavailable_text; and set unavail_text $tide_report_weather_unavailable_text
        set -l c_unavail (set_color $unavail_color)
        _tide_print_item weather "$c_unavail$unavail_text"
        return
    end

    ## --- Format String Replacements ---
    set -l temp_val (math --scale=0 --scale-mode=round "$temp")
    set -l temp_str (printf "%+d°" $temp_val)
    set cond_text (string replace -ra '[\t ]+' ' ' -- "$cond_text")
    set -l cond_emoji (__tide_report_get_weather_emoji "$code")
    set -l wind_val (math --scale=0 --scale-mode=round "$wind")
    set -l wind_str "$wind_val$wind_unit"
    set -l humidity_str "$humidity%"
    set -l feels_like_val (math --scale=0 --scale-mode=round "$feels_like")
    set -l feels_like_str (printf "%+d°" $feels_like_val)
    set -l wind_arrow (__tide_report_get_wind_arrow "$wind_dir")
    set -l uv_str "$uv_index"

    set -l fmt_src "%c %t %d%w"
    set -q tide_report_weather_format; and set fmt_src $tide_report_weather_format
    set -l fmt_str (string join ' ' $fmt_src)
    set -l time_fmt "%H:%M"
    set -q tide_time_format; and test -n "$tide_time_format"; and set time_fmt $tide_time_format
    set -l sunrise_str ""
    set -l sunset_str ""
    if string match -q '*%S*' -- "$fmt_str"
        if not functions -q __tide_report_format_unix_time
            source (status dirname)/_tide_report_time_helpers.fish
        end
        set sunrise_str (__tide_report_format_unix_time "$sunrise_utc" $time_fmt)
    end
    if string match -q '*%s*' -- "$fmt_str"
        if not functions -q __tide_report_format_unix_time
            source (status dirname)/_tide_report_time_helpers.fish
        end
        set sunset_str (__tide_report_format_unix_time "$sunset_utc" $time_fmt)
    end

    set -l out (__tide_report_render_weather "$temp_str" "$feels_like_str" "$cond_emoji" "$cond_text" "$wind_str" "$wind_arrow" "$humidity_str" "$uv_str" "$sunrise_str" "$sunset_str")
    _tide_print_item weather "$out"
end

## --- Map wttr.in weatherCode to emoji or Nerd Font icon based on tide_report_icon_theme ---
function __tide_report_get_weather_emoji --description "Map wttr.in weatherCode to a weather emoji or Nerd Font glyph" --argument-names code theme_override
    set -l theme hybrid
    if set -q theme_override[1]; and test -n "$theme_override"
        set theme "$theme_override"
    else if set -q tide_report_icon_theme; and test -n "$tide_report_icon_theme"
        set theme "$tide_report_icon_theme"
    end
    if test "$theme" = nerd
        switch "$code"
            case 113; echo "󰖙" # Sunny / Clear
            case 116; echo "󰖕" # Partly cloudy
            case 119; echo "󰖐" # Cloudy
            case 122; echo "󰖔" # Overcast
            case 143 248 260; echo "󰖑" # Mist / Fog
            case 176 263 266 293 296 299 302 353 356; echo "󰖗" # Light Rain / Drizzle / Showers
            case 305 308 359; echo "󰖖" # Heavy Rain
            case 179 182 185 281 284 311 314 317 320 323 326 329 332 335 350 362 365 368 371 374 377; echo "󰖘" # Sleet / Snow
            case 227 230 338; echo "󰜗" # Heavy Snow / Blizzard
            case 200 386 389 392 395; echo "󰙾" # Thunderstorm
            case '*'; echo "󰋗" # Default
        end
        return
    end
    switch "$code"
        case 113; echo "☀️" # Sunny / Clear
        case 116; echo "🌤️" # Partly cloudy
        case 119; echo "☁️" # Cloudy
        case 122; echo "🌥️" # Overcast
        case 143 248 260; echo "🌫️" # Mist / Fog
        case 176 263 266 293 296 299 302 353 356; echo "🌦️" # Light Rain / Drizzle / Showers
        case 305 308 359; echo "🌧️" # Heavy Rain
        case 179 182 185 281 284 311 314 317 320 323 326 329 332 335 350 362 365 368 371 374 377; echo "🌨️" # Sleet / Snow
        case 227 230 338; echo "❄️" # Heavy Snow / Blizzard
        case 200 386 389 392 395; echo "⛈️" # Thunderstorm
        case '*'; echo "❓" # Default
    end
end

## --- Map wttr.in wind direction to a vector arrow (direction wind is blowing TO) ---
# Uses bold Material Design Nerd Font arrows for hybrid/nerd themes, plain Unicode arrows for unicode.
function __tide_report_get_wind_arrow --description "Convert wttr.in wind direction string to an arrow glyph" --argument-names direction theme_override
    set -l use_nf true
    if set -q theme_override[1]; and test -n "$theme_override"
        test "$theme_override" = unicode; and set use_nf false
    else if set -q tide_report_icon_theme; and test "$tide_report_icon_theme" = unicode
        set use_nf false
    else if set -q tide_report_use_nerd_font; and test "$tide_report_use_nerd_font" = false
        set use_nf false
    end
    if $use_nf
        switch "$direction"
            case "N"; echo "󰁆" # from N -> to S
            case "NNE" "NE"; echo "󰦸" # from NE -> to SW
            case "ENE" "E"; echo "󰁎" # from E -> to W
            case "ESE" "SE"; echo "󰧄" # from SE -> to NW
            case "SSE" "S"; echo "󰁞" # from S -> to N
            case "SSW" "SW"; echo "󰧆" # from SW -> to NE
            case "WSW" "W"; echo "󰁕" # from W -> to E
            case "WNW" "NW" "NNW"; echo "󰦺" # from NW/NNW -> to SE
            case "*"; echo ""
        end
    else
        switch "$direction"
            case "N"; echo "↓"
            case "NNE" "NE"; echo "↙"
            case "ENE" "E"; echo "←"
            case "ESE" "SE"; echo "↖"
            case "SSE" "S"; echo "↑"
            case "SSW" "SW"; echo "↗"
            case "WSW" "W"; echo "→"
            case "WNW" "NW" "NNW"; echo "↘"
            case "*"; echo ""
        end
    end
end
