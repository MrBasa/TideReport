## TideReport :: Tide Prompt Item
## This function handles all logic for displaying the tide prediction module.

function _tide_item_tide --description "Fetches and displays next high or low tide"
    set -l unavail_color red
    set -q tide_report_tide_unavailable_color; and set unavail_color $tide_report_tide_unavailable_color
    set -l unavail_text "🌊…"
    set -q tide_report_tide_unavailable_text; and set unavail_text $tide_report_tide_unavailable_text

    if not set -q tide_report_tide_station_id
        set -l _unavail_color (set_color $unavail_color)
        set -l output "$_unavail_color$unavail_text!stationID"
        _tide_print_item tide $output
        return
    end

    if not functions -q _tide_report_handle_async_tide
        source (status dirname)/_tide_report_handle_async_tide.fish
    end

    set -l refresh_seconds 14400
    set -q tide_report_tide_refresh_seconds; and set refresh_seconds $tide_report_tide_refresh_seconds
    set -l expire_seconds 28800
    set -q tide_report_tide_expire_seconds; and set expire_seconds $tide_report_tide_expire_seconds
    set -l timeout_ms 6000
    set -q tide_report_service_timeout_millis; and set timeout_ms $tide_report_service_timeout_millis
    set -l timeout_sec (math --scale=0 "$timeout_ms / 1000")
    set -l cache_file "$HOME/.cache/tide-report/tide.json"

    set -l output (_tide_report_handle_async_tide \
        "$cache_file" "" $refresh_seconds $expire_seconds \
        "" "$unavail_text" "$unavail_color" "!data" \
        "$timeout_sec" "")

    _tide_print_item tide $output
end
