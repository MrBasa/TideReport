## TideReport :: Open-Meteo weather provider
## Resolved location can come from: env TIDE_REPORT_RESOLVED_LOCATION (lat,lon),
## IP geo when location empty, lat,lon pattern in tide_report_weather_location, or geocoding API.

function __tide_report_provider_weather_openmeteo --description "Fetch weather from Open-Meteo, normalize, and write weather.json" --argument-names weather_cache timeout_sec lock_var
    set -l _dir (status dirname)
    if not functions -q __tide_report_iso8601_to_unix
        source "$_dir/_tide_report_time_helpers.fish"
    end
    if not functions -q __tide_report_openmeteo_resolve_location
        source "$_dir/_tide_report_weather_helpers.fish"
    end
    if not functions -q __tide_report_write_json_cache
        source "$_dir/_tide_report_cache_helpers.fish"
    end

    set -l weather_loc ""
    set -q tide_report_weather_location; and set weather_loc $tide_report_weather_location
    set -l user_agent "tide-report/unknown"
    set -q tide_report_user_agent; and set user_agent $tide_report_user_agent

    set -l resolved
    if not set resolved (__tide_report_openmeteo_resolve_location "$weather_loc" "$timeout_sec" true)
        functions -q _tide_report_log_expected && _tide_report_log_expected weather "geocoding failed or invalid location"
        return
    end
    set -l lat $resolved[1]
    set -l lon $resolved[2]
    set -l tz $resolved[3]

    set -l tz_escaped (string escape --style url "$tz")
    set -l forecast_url "https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m,wind_direction_10m,uv_index,apparent_temperature&daily=sunrise,sunset&timezone=$tz_escaped"
    set -l forecast_data (curl -s -A "$user_agent" --max-time $timeout_sec "$forecast_url")
    if test $status -ne 0; or test -z "$forecast_data"
        functions -q _tide_report_log_expected && _tide_report_log_expected weather "API unavailable or invalid response"
        return
    end
    set -l extract_line (printf "%s" "$forecast_data" | jq -e -r '
        if (.current.temperature_2m == null) then
            error("missing temp")
        else
            [
                .current.temperature_2m,
                (.current.apparent_temperature // .current.temperature_2m),
                .current.weather_code,
                .current.wind_speed_10m,
                .current.wind_direction_10m,
                .current.relative_humidity_2m,
                (.current.uv_index // 0),
                (.daily.sunrise[0] // ""),
                (.daily.sunset[0] // "")
            ] | map(tostring) | join("\t")
        end
    ' 2>/dev/null)
    if test $status -ne 0; or test -z "$extract_line"
        functions -q _tide_report_log_expected && _tide_report_log_expected weather "API unavailable or invalid response"
        return
    end
    set -l tc ""
    set -l fc ""
    set -l wmo ""
    set -l wk ""
    set -l deg ""
    set -l hu ""
    set -l uv ""
    set -l sunrise_iso ""
    set -l sunset_iso ""
    printf '%s\n' "$extract_line" | read -d \t tc fc wmo wk deg hu uv sunrise_iso sunset_iso

    set -l tf (math --scale=0 --scale-mode=round "$tc * 9 / 5 + 32")
    set -l ff (math --scale=0 --scale-mode=round "$fc * 9 / 5 + 32")
    set -l cc (__tide_report_wmo_to_condition_code "$wmo")
    set -l ct (__tide_report_wmo_to_condition_text "$wmo")
    set -l wm (math --scale=0 --scale-mode=round "$wk * 0.621371")
    set -l wd (__tide_report_degrees_to_16point "$deg")
    set -l su ""
    set -l sv ""
    if test -n "$sunrise_iso"
        set su (__tide_report_iso8601_to_unix "$sunrise_iso")
    end
    if test -n "$sunset_iso"
        set sv (__tide_report_iso8601_to_unix "$sunset_iso")
    end
    set -l normalized (__tide_report_build_weather_normalized_json $tc $tf $fc $ff $cc "$ct" $wk $wm "$wd" $hu $uv "$su" "$sv")
    if test -n "$normalized"; and printf "%s" "$normalized" | jq -e '.temp_c != null' 2>/dev/null >/dev/null
        __tide_report_write_json_cache "$weather_cache" "$normalized"
        __tide_report_write_weather_fields_sidecar "$weather_cache" "$tc" "$tf" "$fc" "$ff" "$cc" "$wk" "$wm" "$wd" "$hu" "$uv" "$su" "$sv" "$ct"
    end
end

## --- WMO weather code → our condition_code (WWO 113, 116, ...) ---
function __tide_report_wmo_to_condition_code --description "Map Open-Meteo WMO code to our condition_code" --argument-names wmo
    switch "$wmo"
        case 0; echo 113
        case 1 2; echo 116
        case 3; echo 122
        case 45 48; echo 143
        case 51 53 55 56 57 61 63 65 66 67 80 81 82; echo 296
        case 71 73 75 77 85 86; echo 338
        case 95 96 99; echo 200
        case '*'; echo 119
    end
end

## --- WMO → short condition text ---
function __tide_report_wmo_to_condition_text --description "Map Open-Meteo WMO code to a short condition text" --argument-names wmo
    switch "$wmo"
        case 0; echo "Clear"
        case 1; echo "Mainly clear"
        case 2; echo "Partly cloudy"
        case 3; echo "Overcast"
        case 45 48; echo "Foggy"
        case 51 53 55; echo "Drizzle"
        case 56 57; echo "Freezing drizzle"
        case 61 63 65; echo "Rain"
        case 66 67; echo "Freezing rain"
        case 71 73 75; echo "Snow"
        case 77; echo "Snow grains"
        case 80 81 82; echo "Rain showers"
        case 85 86; echo "Snow showers"
        case 95 96 99; echo "Thunderstorm"
        case '*'; echo "Unknown"
    end
end

## --- Wind direction degrees → 16-point compass ---
function __tide_report_degrees_to_16point --description "Convert wind direction in degrees to 16-point compass value" --argument-names deg
    set -l d (math "floor($deg + 11.25) % 360 / 22.5")
    switch $d
        case 0; echo "N"
        case 1; echo "NNE"
        case 2; echo "NE"
        case 3; echo "ENE"
        case 4; echo "E"
        case 5; echo "ESE"
        case 6; echo "SE"
        case 7; echo "SSE"
        case 8; echo "S"
        case 9; echo "SSW"
        case 10; echo "SW"
        case 11; echo "WSW"
        case 12; echo "W"
        case 13; echo "WNW"
        case 14; echo "NW"
        case 15; echo "NNW"
        case '*'; echo "N"
    end
end
