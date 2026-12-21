## TideReport :: Detached fish subprocess spawns for background cache fetches
##
## Fish does not reliably background function calls with `&`; external `fish script &` does.

function __tide_report_spawn_config_lines --description "Build set -gx/-g lines for present TideReport config variables"
    for v in $argv
        if set -q $v
            set -l escaped (string escape --style script -- $$v)
            if set -qx $v
                printf 'set -gx %s %s\n' "$v" (string join ' ' -- $escaped)
            else
                printf 'set -g %s %s\n' "$v" (string join ' ' -- $escaped)
            end
        end
    end
end

function __tide_report_spawn_common_config --description "Config vars passed to detached fetch subprocesses"
    __tide_report_spawn_config_lines \
        HOME PATH \
        tide_report_user_agent tide_report_log_expected \
        tide_report_weather_provider tide_report_weather_location \
        tide_report_wttr_url tide_report_weather_language tide_report_units \
        tide_report_moon_provider tide_report_service_timeout_millis \
        tide_report_tide_station_id tide_time_format TZ _tide_report_version
end

function __tide_report_spawn_fish_inline --description "Run an inline fish script in a detached subprocess (no temp file)"
    set -l script_body (string join \n -- $argv | string collect)
    command fish --no-config -c "$script_body" >/dev/null 2>&1 &
    disown 2>/dev/null
end

function __tide_report_spawn_call --description "Run a TideReport function in a detached fish subprocess" --argument-names source_file func_name
    set -l dir (status dirname)
    set -l lines
    set -a lines "set -g fish_function_path "(string escape --style script -- "$dir")" \$fish_function_path"
    set -a lines (__tide_report_spawn_common_config)
    set -l source_path "$dir/$source_file"
    string match -q '/*' -- "$source_file"; and set source_path "$source_file"
    set -a lines "source "(string escape --style script -- "$source_path")
    set -l call "$func_name"
    for arg in $argv[3..-1]
        set call "$call "(string escape --style script -- "$arg")
    end
    set -a lines $call
    __tide_report_spawn_fish_inline $lines
end

function __tide_report_spawn_weather_fetch --description "Refresh weather.json in a detached fish subprocess" --argument-names cache_file timeout_sec lock_var parent_pid resolved
    set -l dir (status dirname)
    set -l lines
    set -a lines "set -g fish_function_path "(string escape --style script -- "$dir")" \$fish_function_path"
    set -a lines (__tide_report_spawn_common_config)
    set -a lines "source "(string escape --style script -- "$dir/_tide_report_handle_async_weather.fish")
    if test -n "$parent_pid"
        set -a lines "set -gx TIDE_REPORT_PARENT_PID "(string escape --style script -- "$parent_pid")
    end
    if test -n "$resolved"
        set -a lines "set -gx TIDE_REPORT_RESOLVED_LOCATION "(string escape --style script -- "$resolved")
    end
    set -a lines "__tide_report_fetch_weather "(string escape --style script -- "$cache_file")" $timeout_sec "(string escape --style script -- "$lock_var")
    __tide_report_spawn_fish_inline $lines
end

function __tide_report_spawn_github_fetch --description "Fetch GitHub repo stats in a detached fish subprocess" --argument-names api_slug cache_file timeout_sec lock_var
    __tide_report_spawn_call "_tide_report_github_fetch.fish" __tide_report_fetch_github \
        "$api_slug" "$cache_file" "$timeout_sec" "$lock_var"
end

function __tide_report_spawn_github_ci_fetch --description "Fetch GitHub CI status in a detached fish subprocess" --argument-names api_slug branch ci_cache_file timeout_sec lock_var
    __tide_report_spawn_call "_tide_report_github_fetch.fish" __tide_report_fetch_github_ci \
        "$api_slug" "$branch" "$ci_cache_file" "$timeout_sec" "$lock_var"
end

function __tide_report_spawn_moon_wttr_fetch --description "Fetch moon phase from wttr.in in a detached fish subprocess" --argument-names moon_cache timeout_sec lock_var
    __tide_report_spawn_call "_tide_report_provider_moon_wttr.fish" __tide_report_provider_moon_wttr \
        "$moon_cache" "$timeout_sec" "$lock_var"
end

function __tide_report_spawn_tide_fetch --description "Fetch tide predictions from NOAA in a detached fish subprocess" --argument-names url cache_file lock_var timeout_sec
    __tide_report_spawn_call "_tide_report_tide_helpers.fish" __tide_report_fetch_tide \
        "$url" "$cache_file" "$lock_var" "$timeout_sec"
end
