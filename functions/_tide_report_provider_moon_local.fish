## Local moon phase provider (offline)
##
## Produces a normalized moon.json:
##   { "phase": "Full Moon" }
## Phase names are chosen to match __tide_report_get_moon_emoji.

## Map phase fraction [0,1) to phase name using centered 8-phase buckets (0–7).
## Primary phases are centered on 0.00 (New), 0.25 (First Quarter), 0.50 (Full),
## and 0.75 (Last Quarter), each spanning ±1/16 (±0.0625) of a lunation.
function __tide_report_moon_phase_name_from_fraction --description "Map phase fraction to phase name" --argument-names phase_fraction
    if test -z "$phase_fraction"
        return 1
    end
    set -l bucket (math "(floor(($phase_fraction) * 8 + 0.5) % 8 + 8) % 8" 2>/dev/null)
    if test $status -ne 0; or test -z "$bucket"
        return 1
    end
    switch $bucket
        case 0
            echo "New Moon"
        case 1
            echo "Waxing Crescent"
        case 2
            echo "First Quarter"
        case 3
            echo "Waxing Gibbous"
        case 4
            echo "Full Moon"
        case 5
            echo "Waning Gibbous"
        case 6
            echo "Last Quarter"
        case 7
            echo "Waning Crescent"
        case '*'
            return 1
    end
end

## Map Unix timestamp to a human-readable moon phase name using the local model.
function __tide_report_moon_phase_from_unix --description "Map Unix time to a human-readable moon phase name" --argument-names unix_time
    if not functions -q __tide_report_moon_phase_fraction_from_unix
        source (status dirname)/_tide_report_moon_math.fish
    end
    set -l phase_fraction (__tide_report_moon_phase_fraction_from_unix $unix_time)
    if test -z "$phase_fraction"
        return 1
    end
    __tide_report_moon_phase_name_from_fraction $phase_fraction
end

## Write a normalized moon.json using the offline local moon phase model.
function __tide_report_provider_moon_local --description "Write normalized moon.json using offline local moon phase model" --argument-names moon_cache timeout_sec lock_var
    set -l now (command date +%s)
    set -l phase (__tide_report_moon_phase_from_unix $now)
    if test -z "$phase"
        if test -n "$lock_var"
            __tide_report_lock_release "$lock_var"
        end
        return 1
    end

    set -l moon_json (printf '{"phase":"%s"}\n' "$phase")
    if not functions -q __tide_report_write_json_cache
        source (status dirname)/_tide_report_cache_helpers.fish
    end
    __tide_report_write_json_cache "$moon_cache" "$moon_json"
    set -l st $status
    if test -n "$lock_var"
        __tide_report_lock_release "$lock_var"
    end
    return $st
end
