## TideReport :: wttr.in moon provider (moon-only fetch)
## Used when moon provider is wttr but weather provider is not wttr (so we need a separate moon request).

function __tide_report_provider_moon_wttr --description "Fetch moon phase from wttr.in and write normalized moon.json" --argument-names moon_cache timeout_sec lock_var
    function _remove_lock_moon --description "Clear wttr.in moon provider lock when process exits" --on-process-exit $fish_pid --on-signal INT --on-signal TERM --inherit-variable lock_var
        __tide_report_lock_release "$lock_var"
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
        functions -q _tide_report_log_expected && _tide_report_log_expected moon "wttr.in unavailable or no moon data"
        return
    end
    set -l phase (printf "%s" "$fetched_data" | jq -r '.weather[0].astronomy[0].moon_phase // ""')
    if test -n "$phase"
        set -l moon_json (jq -n --arg phase "$phase" '{phase:$phase}')
        if not functions -q __tide_report_write_json_cache
            source (status dirname)/_tide_report_cache_helpers.fish
        end
        __tide_report_write_json_cache "$moon_cache" "$moon_json"
    else
        functions -q _tide_report_log_expected && _tide_report_log_expected moon "wttr.in unavailable or no moon data"
    end
end
