## TideReport :: Moon Prompt Item
##
## Owns moon data and moon.json cache. Dispatches by tide_report_moon_provider (local | wttr).
## When moon=wttr and weather=wttr, one request fills both. Handler in _tide_report_handle_async_moon.fish.
function _tide_item_moon --description "Displays moon phase, fetches asynchronously from JSON"
    if not functions -q _tide_report_handle_async_moon
        source (status dirname)/_tide_report_handle_async_moon.fish
    end
    set -l item_name "moon"
    set -l cache_file "$HOME/.cache/tide-report/moon.json"
    set -l refresh_seconds 14400
    set -q tide_report_moon_refresh_seconds; and set refresh_seconds $tide_report_moon_refresh_seconds
    set -l expire_seconds 28800
    set -q tide_report_moon_expire_seconds; and set expire_seconds $tide_report_moon_expire_seconds
    set -l unavailable_text "🌙…"
    set -q tide_report_moon_unavailable_text; and set unavailable_text $tide_report_moon_unavailable_text
    set -l unavailable_color red
    set -q tide_report_moon_unavailable_color; and set unavailable_color $tide_report_moon_unavailable_color
    set -l timeout_ms 6000
    set -q tide_report_service_timeout_millis; and set timeout_ms $tide_report_service_timeout_millis
    set -l timeout_sec (math --scale=0 "$timeout_ms / 1000")

    if _tide_report_handle_async_moon \
        $item_name \
        $cache_file \
        $refresh_seconds \
        $expire_seconds \
        $unavailable_text \
        $unavailable_color \
        $timeout_sec

        __tide_report_parse_moon "$cache_file"
    end
end

## --- Parser Function (reads normalized moon.json) ---
function __tide_report_parse_moon --description "Parse moon.json and print the corresponding moon emoji" --argument-names cache_file
    set -l moon_phase_text ""
    if test -f "$cache_file"
        set moon_phase_text (string match -rg --max-matches=1 '"phase"\s*:\s*"([^"]+)"' <? "$cache_file" 2>/dev/null)
    end

    if test -z "$moon_phase_text"
        set -l unavail_color red
        set -q tide_report_moon_unavailable_color; and set unavail_color $tide_report_moon_unavailable_color
        set -l unavail_text "🌙…"
        set -q tide_report_moon_unavailable_text; and set unavail_text $tide_report_moon_unavailable_text
        set -l c_unavail (set_color $unavail_color)
        _tide_print_item moon "$c_unavail$unavail_text"
        return
    end

    set -l moon_emoji (__tide_report_get_moon_emoji "$moon_phase_text")
    _tide_print_item moon $moon_emoji
end

## --- Map moon phase text to emoji or Nerd Font icon based on tide_report_icon_theme ---
function __tide_report_get_moon_emoji --description "Map a moon phase name to its emoji or Nerd Font glyph" --argument-names phase_text theme_override
    set -l theme hybrid
    if set -q theme_override[1]; and test -n "$theme_override"
        set theme "$theme_override"
    else if set -q tide_report_icon_theme; and test -n "$tide_report_icon_theme"
        set theme "$tide_report_icon_theme"
    end
    if test "$theme" = nerd
        switch "$phase_text"
            case "New Moon"; echo ""
            case "Waxing Crescent"; echo ""
            case "First Quarter"; echo ""
            case "Waxing Gibbous"; echo ""
            case "Full Moon"; echo ""
            case "Waning Gibbous"; echo ""
            case "Last Quarter"; echo ""
            case "Waning Crescent"; echo ""
            case "*"; echo "󰋗"
        end
        return
    end
    switch "$phase_text"
        case "New Moon"; echo "🌑"
        case "Waxing Crescent"; echo "🌒"
        case "First Quarter"; echo "🌓"
        case "Waxing Gibbous"; echo "🌔"
        case "Full Moon"; echo "🌕"
        case "Waning Gibbous"; echo "🌖"
        case "Last Quarter"; echo "🌗"
        case "Waning Crescent"; echo "🌘"
        case "*"; echo "❓"
    end
end
