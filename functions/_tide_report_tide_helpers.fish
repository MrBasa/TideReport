## TideReport :: Tide helpers (parse, render, fetch)
##
## Shared by _tide_item_tide and _tide_report_handle_async_tide.

function __tide_report_render_tide --description "Render tide segment from type (H/L), time_str, value_metric, show_level" --argument-names type time_str value_metric show_level
    set -q type || set type "H"
    set -q time_str || set time_str ""
    set -q value_metric || set value_metric ""
    set -q show_level || set show_level "true"

    set -l tide_icon "🌊"
    set -q tide_report_tide_icon; and set tide_icon "$tide_report_tide_icon"
    set -l sym_high "󰁞"
    set -q tide_report_tide_symbol_high; and set sym_high "$tide_report_tide_symbol_high"
    set -l sym_low "󰁆"
    set -q tide_report_tide_symbol_low; and set sym_low "$tide_report_tide_symbol_low"
    set -l col_high 50FA7B
    set -q tide_report_tide_color_high; and set col_high "$tide_report_tide_color_high"
    set -l col_low FFB86C
    set -q tide_report_tide_color_low; and set col_low "$tide_report_tide_color_low"
    set -l seg_col 0087AF
    set -q tide_tide_color; and set seg_col "$tide_tide_color"

    set -l arrow_symbol "$sym_low"
    set -l arrow_color_name "$col_low"
    if test "$type" = "H"
        set arrow_symbol "$sym_high"
        set arrow_color_name "$col_high"
    end
    set -l arrow_color (set_color $arrow_color_name)
    set -l segment_color (set_color $seg_col)
    set -l output_string "$tide_icon$arrow_color$arrow_symbol$segment_color$time_str"

    if test "$show_level" = "true"; and test -n "$value_metric"
        set -l unit_suffix "m"
        set -l level_value "$value_metric"
        if set -q tide_report_units; and test "$tide_report_units" = "u"
            set level_value (math --scale=1 --scale-mode=round "$value_metric * 3.28084")
            set unit_suffix "ft"
        else
            set level_value (math --scale=1 --scale-mode=round "$value_metric")
        end
        if test -n "$level_value"
            set output_string "$output_string $level_value$unit_suffix"
        end
    end
    echo "$output_string"
end

function __tide_report_write_tide_schedule --description "Precompute tide schedule sidecar for zero-fork prompt scans" --argument-names cache_file
    if not functions -q __tide_report_noaa_gmt_to_unix; or not functions -q __tide_report_gnu_date_cmd; or not functions -q __tide_report_format_unix_time
        source (status dirname)/_tide_report_time_helpers.fish
    end
    test -f "$cache_file"; or return 1

    set -l time_format "%H:%M"
    if set -q tide_time_format; and test -n "$tide_time_format"
        set time_format "$tide_time_format"
    end
    set -l tz_tag ""
    set -q TZ; and set tz_tag "$TZ"

    set -l schedule_file "$cache_file.schedule"
    set -l tmp_file "$schedule_file.$fish_pid.tmp"
    set -l lines "$time_format|$tz_tag"

    set -l rows (jq -r '.predictions[] | select(.v != null and .v != "") | "\(.t)\t\(.type)\t\(.v)"' "$cache_file" 2>/dev/null)
    for row in $rows
        set -l date_str ""
        set -l tide_type ""
        set -l tide_val ""
        printf '%s\n' "$row" | read -l -d \t date_str tide_type tide_val
        test -n "$date_str"; or continue
        set -l epoch (__tide_report_noaa_gmt_to_unix "$date_str")
        set -l fmt_time (__tide_report_format_unix_time "$epoch" "$time_format")
        if string match -qr '^[0-9]+$' -- "$epoch"; and test -n "$fmt_time"
            set -a lines (printf "%s\t%s\t%s\t%s" "$epoch" "$tide_type" "$tide_val" "$fmt_time")
        end
    end

    if test (count $lines) -gt 1
        mkdir -p (path dirname -- "$schedule_file") 2>/dev/null
        printf "%s\n" $lines > "$tmp_file"
        and command mv -f "$tmp_file" "$schedule_file"
    end
end

function __tide_report_parse_tide --description "Parse tide.json and compute the next tide time and level" --argument-names now cache_file gnu_date_cmd
    if not test -f "$cache_file"
        return 1
    end

    set -l time_format "%H:%M"
    if set -q tide_time_format; and test -n "$tide_time_format"
        set time_format "$tide_time_format"
    end
    set -l tz_tag ""
    set -q TZ; and set tz_tag "$TZ"
    set -l show_level "true"
    set -q tide_report_tide_show_level; and test "$tide_report_tide_show_level" != "true"; and set show_level "false"

    if test -z "$now"
        set -l mtime (path mtime -- "$cache_file" 2>/dev/null)
        set -l rel (path mtime -R -- "$cache_file" 2>/dev/null)
        if string match -qr '^[0-9]+$' -- "$mtime"; and string match -qr '^-?[0-9]+$' -- "$rel"
            set now (math "$mtime + $rel")
        else
            set now (command date +%s)
        end
    end

    # Fast path: zero-fork scan of precomputed tide.json.schedule sidecar
    set -l schedule_file "$cache_file.schedule"
    if test -f "$schedule_file"
        set -l s_mtime (path mtime -- "$schedule_file" 2>/dev/null)
        set -l c_mtime (path mtime -- "$cache_file" 2>/dev/null)
        if string match -qr '^[0-9]+$' -- "$s_mtime"; and string match -qr '^[0-9]+$' -- "$c_mtime"; and test "$s_mtime" -ge "$c_mtime"
            set -l header ""
            set -l found false
            set -l pred_type ""
            set -l pred_val ""
            set -l pred_time ""
            set -l header_ok false
            begin
                if read -l header
                    if test "$header" = "$time_format|$tz_tag"
                        set header_ok true
                        while read -l -d \t e t v ft
                            if string match -qr '^[0-9]+$' -- "$e"; and test "$e" -gt "$now"
                                set found true
                                set pred_type "$t"
                                set pred_val "$v"
                                set pred_time "$ft"
                                break
                            end
                        end
                    end
                end
            end <? "$schedule_file" 2>/dev/null

            if $header_ok
                if $found
                    __tide_report_render_tide "$pred_type" "$pred_time" "$pred_val" "$show_level"
                    return 0
                end
                return 1
            end
        end
    end

    # Fallback path: jq + date conversion (lazily creates sidecar under $HOME/.cache/)
    if not functions -q __tide_report_noaa_gmt_to_unix; or not functions -q __tide_report_gnu_date_cmd; or not functions -q __tide_report_format_unix_time
        source (status dirname)/_tide_report_time_helpers.fish
    end

    set -l current_time_str (command date -u +"%Y-%m-%d %H:%M")

    set -l next_tide (jq -r --arg now_str "$current_time_str" '
        ([.predictions[]
        | select(.t > $now_str)
        | select(.v != null and .v != "")
        | "\(.t);\(.type);\(.v)"] | first // empty)
        ' "$cache_file" 2>/dev/null)

    if test -z "$next_tide"
        return 1
    end

    set -l date_str ""
    set -l tide_type ""
    set -l tide_value_metric ""
    echo "$next_tide" | read --delimiter ";" date_str tide_type tide_value_metric

    set -l epoch (__tide_report_noaa_gmt_to_unix "$date_str")
    set -l tide_time (__tide_report_format_unix_time $epoch $time_format)

    if string match -q "$HOME/.cache/*" "$cache_file"
        __tide_report_write_tide_schedule "$cache_file"
    end

    if test -n "$epoch"; and test -n "$tide_time"
        __tide_report_render_tide "$tide_type" "$tide_time" "$tide_value_metric" "$show_level"
        return 0
    end
    return 1
end

function __tide_report_fetch_tide --description "Fetch tide predictions from NOAA and update tide.json cache" --argument-names url cache_file lock_var timeout_sec
    set -l _dir (status dirname)
    if not functions -q __tide_report_write_json_cache
        source "$_dir/_tide_report_cache_helpers.fish"
    end
    if not functions -q __tide_report_lock_release
        source "$_dir/_tide_report_lock_helpers.fish"
    end
    function _remove_lock --description "Clear tide fetch lock when process exits" --on-process-exit $fish_pid --on-signal INT --on-signal TERM --inherit-variable lock_var
        __tide_report_lock_release "$lock_var"
    end
    set -l timeout_ms 6000
    set -q tide_report_service_timeout_millis; and set timeout_ms $tide_report_service_timeout_millis
    set -q timeout_sec[1]; and test -n "$timeout_sec"; or set timeout_sec (math --scale=0 "$timeout_ms / 1000")
    set -l user_agent "tide-report/unknown"
    set -q tide_report_user_agent; and set user_agent $tide_report_user_agent
    set -l tide_data (curl -s -A "$user_agent" --max-time $timeout_sec "$url")
    set -l curl_status $status
    if test $curl_status -ne 0; or test -z "$tide_data"
        functions -q _tide_report_log_expected && _tide_report_log_expected tide "NOAA API unavailable or invalid response"
        return
    end
    if printf "%s" "$tide_data" | jq -e '.predictions | length > 0' 2>/dev/null >/dev/null
        __tide_report_write_json_cache "$cache_file" "$tide_data"
        __tide_report_write_tide_schedule "$cache_file"
    else
        functions -q _tide_report_log_expected && _tide_report_log_expected tide "NOAA API unavailable or invalid response"
    end
end
