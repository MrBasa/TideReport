## TideReport :: Tide async fetch
##
## Manages tide.json cache validity and triggers background NOAA fetches.

function _tide_report_handle_async_tide --description "Manage tide.json cache, trigger fetch, return formatted output" --argument-names cache_file now refresh_seconds expire_seconds gnu_date_cmd unavailable_text unavailable_color parse_failed_suffix timeout_sec url
    set -l _dir (status dirname)
    if not functions -q __tide_report_cache_state
        source "$_dir/_tide_report_cache_helpers.fish"
    end
    if not functions -q __tide_report_lock_acquire
        source "$_dir/_tide_report_lock_helpers.fish"
    end
    if not functions -q __tide_report_parse_tide
        source "$_dir/_tide_report_tide_helpers.fish"
    end

    set -l _unavail_color (set_color $unavailable_color)
    set -l output "$_unavail_color$unavailable_text"

    set -l _state (__tide_report_cache_state "$cache_file" "$now" $refresh_seconds $expire_seconds)
    set -l trigger_fetch false
    set -l cache_valid false
    test "$_state[1]" = true; and set trigger_fetch true
    test "$_state[2]" = true; and set cache_valid true

    if $cache_valid
        set -l parsed ""
        if set parsed (__tide_report_parse_tide "$now" "$cache_file" "$gnu_date_cmd")
            set output $parsed
        else
            set output "$_unavail_color$unavailable_text$parse_failed_suffix"
            set trigger_fetch true
        end
    end

    if $trigger_fetch
        set -l lock_name "tide"
        if __tide_report_lock_acquire "$lock_name" "" 120
            if not functions -q __tide_report_spawn_tide_fetch
                source "$_dir/_tide_report_spawn_helpers.fish"
            end
            if test -z "$url"
                set -l current_date (command date +%Y%m%d)
                set url "https://api.tidesandcurrents.noaa.gov/api/prod/datagetter?product=predictions&interval=hilo&datum=MLLW&time_zone=gmt&units=metric&format=json"
                set url "$url&station=$tide_report_tide_station_id"
                set url "$url&begin_date=$current_date"
                set url "$url&range=48"
            end
            __tide_report_spawn_tide_fetch "$url" "$cache_file" "$lock_name" "$timeout_sec"
        end
    end

    echo "$output"
end
