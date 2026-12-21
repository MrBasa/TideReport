## TideReport :: wttr.in weather provider
## One j1 request fills weather.json + moon.json.

function __tide_report_provider_weather_wttr --description "Fetch weather and moon data from wttr.in and normalize to JSON caches" --argument-names weather_cache timeout_sec lock_var
    set -l _dir (status dirname)
    if not functions -q __tide_report_time_string_to_unix
        source "$_dir/_tide_report_time_helpers.fish"
    end
    if not functions -q __tide_report_build_weather_normalized_json_from_wttr_extract
        source "$_dir/_tide_report_weather_helpers.fish"
    end
    if not functions -q __tide_report_write_json_cache
        source "$_dir/_tide_report_cache_helpers.fish"
    end

    set -l wttr_url "https://wttr.in"
    set -q tide_report_wttr_url; and set wttr_url $tide_report_wttr_url
    set -l weather_loc ""
    set -q tide_report_weather_location; and set weather_loc $tide_report_weather_location
    set -l weather_lang en
    set -q tide_report_weather_language; and set weather_lang $tide_report_weather_language
    set -l user_agent "tide-report/unknown"
    set -q tide_report_user_agent; and set user_agent $tide_report_user_agent

    set -l url "$wttr_url/$weather_loc?format=j1&lang=$weather_lang"
    set -l fetched_data (curl -s -A "$user_agent" --max-time $timeout_sec "$url")
    if test $status -ne 0; or test -z "$fetched_data"
        functions -q _tide_report_log_expected && _tide_report_log_expected weather "wttr.in unavailable or invalid response"
        return
    end

    set -l extracted (printf "%s" "$fetched_data" | jq -e -c '
        if (.current_condition | length) == 0 then
            error("invalid")
        else
            {
                sunrise_str: (.weather[0].astronomy[0].sunrise // ""),
                sunset_str: (.weather[0].astronomy[0].sunset // ""),
                moon_phase: (.weather[0].astronomy[0].moon_phase // ""),
                tc: .current_condition[0].temp_C,
                tf: .current_condition[0].temp_F,
                fc: .current_condition[0].FeelsLikeC,
                ff: .current_condition[0].FeelsLikeF,
                cc: .current_condition[0].weatherCode,
                ct: .current_condition[0].weatherDesc[0].value,
                wk: .current_condition[0].windspeedKmph,
                wm: .current_condition[0].windspeedMiles,
                wd: .current_condition[0].winddir16Point,
                hu: .current_condition[0].humidity,
                uv: .current_condition[0].uvIndex
            }
        end
    ' 2>/dev/null)
    if test $status -ne 0; or test -z "$extracted"
        functions -q _tide_report_log_expected && _tide_report_log_expected weather "wttr.in unavailable or invalid response"
        return
    end

    set -l moon_cache "$HOME/.cache/tide-report/moon.json"

    set -l sunrise_str ""
    set -l sunset_str ""
    set -l moon_phase ""
    set -l tc ""
    set -l tf ""
    set -l fc ""
    set -l ff ""
    set -l cc ""
    set -l wk ""
    set -l wm ""
    set -l wd ""
    set -l hu ""
    set -l uv ""
    set -l ct ""
    set -l fields_line (printf "%s" "$extracted" | jq -r '[.sunrise_str, .sunset_str, .moon_phase, .tc, .tf, .fc, .ff, .cc, .wk, .wm, .wd, .hu, .uv, (.ct | gsub("[\t\r\n]+"; " "))] | map(tostring) | join("\t")' 2>/dev/null)
    if test -n "$fields_line"
        printf '%s\n' "$fields_line" | read -d \t sunrise_str sunset_str moon_phase tc tf fc ff cc wk wm wd hu uv ct
    end

    set -l sunrise_utc ""
    set -l sunset_utc ""
    if test -n "$sunrise_str"
        set sunrise_utc (__tide_report_time_string_to_unix (string trim -- $sunrise_str))
    end
    if test -n "$sunset_str"
        set sunset_utc (__tide_report_time_string_to_unix (string trim -- $sunset_str))
    end

    set -l normalized (__tide_report_build_weather_normalized_json_from_wttr_extract "$extracted" "$sunrise_utc" "$sunset_utc")
    if test -n "$normalized"; and string match -qr '"temp_c":[0-9-]' -- "$normalized"
        __tide_report_write_json_cache "$weather_cache" "$normalized"
        __tide_report_write_weather_fields_sidecar "$weather_cache" "$tc" "$tf" "$fc" "$ff" "$cc" "$wk" "$wm" "$wd" "$hu" "$uv" "$sunrise_utc" "$sunset_utc" "$ct"
    end

    set -l moon_provider local
    set -q tide_report_moon_provider; and set moon_provider $tide_report_moon_provider
    if test "$moon_provider" = wttr; and test -n "$moon_phase"
        set -l moon_json (jq -n --arg phase "$moon_phase" '{phase:$phase}')
        __tide_report_write_json_cache "$moon_cache" "$moon_json"
    end
end
