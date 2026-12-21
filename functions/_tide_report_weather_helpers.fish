## TideReport :: Shared weather helpers
##
## Open-Meteo location resolution and normalized weather.json builder.

function __tide_report_read_ip_location_cache --description "Read cached IP geolocation when fresh (shared across shells)" --argument-names now max_age_seconds
    set -l ip_file "$HOME/.cache/tide-report/ip-location"
    test -f "$ip_file"; or return 1
    set -l raw ""
    read -l raw <? "$ip_file" 2>/dev/null
    set -l line (string split '|' -- "$raw")
    set -l lat ""
    set -l lon ""
    if test (count $line) -ge 3
        set lat $line[2]
        set lon $line[3]
    else if test (count $line) -eq 2
        set lat $line[1]
        set lon $line[2]
    else
        return 1
    end
    test -n "$lat"; and test -n "$lon"; or return 1
    set -l mtime (__tide_report_file_mtime "$ip_file")
    test -n "$mtime"; or return 1
    set -l age (math $now - $mtime)
    if test $age -gt $max_age_seconds
        return 1
    end
    echo "$lat,$lon"
end

function __tide_report_openmeteo_ip_geo_response_valid --description "Return success when body is a JSON object" --argument-names body
    test -n "$body"
    printf "%s" "$body" | jq -e 'type == "object"' >/dev/null 2>&1
end

function __tide_report_openmeteo_curl_ip_endpoint --description "GET URL; echo body when HTTP 2xx and JSON object" --argument-names url timeout_sec
    set -l body (curl -s -f -A "$tide_report_user_agent" --max-time $timeout_sec "$url" 2>/dev/null)
    if test $status -ne 0; or test -z "$body"
        return 1
    end
    if not __tide_report_openmeteo_ip_geo_response_valid "$body"
        return 1
    end
    printf "%s" "$body"
end

function __tide_report_openmeteo_fetch_ip_geo --description "Fetch lat/lon (and optional display fields) via HTTPS IP geolocation" --argument-names timeout_sec fields
    set -q fields; or set fields "lat,lon"
    set -l providers \
        "https://ipapi.co/json/" \
        "https://get.geojs.io/v1/ip/geo.json"
    for url in $providers
        if set -l ip_data (__tide_report_openmeteo_curl_ip_endpoint "$url" "$timeout_sec")
            printf "%s" "$ip_data"
            return 0
        end
    end
    return 1
end

function __tide_report_openmeteo_parse_lat_lon --description "Parse lat and lon from a coordinate string (forgiving whitespace)" --argument-names raw
    set -l trimmed (string trim -- "$raw")
    if not string match -qr '^-?[0-9]+\.?[0-9]*\s*,\s*-?[0-9]+\.?[0-9]*$' -- "$trimmed"
        return 1
    end
    set -l parts (string split ',' -- "$trimmed")
    set -l lat (string trim -- $parts[1])
    set -l lon (string trim -- $parts[2])
    if test -z "$lat"; or test -z "$lon"
        return 1
    end
    echo "$lat"
    echo "$lon"
end

function __tide_report_openmeteo_geocode --description "Geocode a place name via Open-Meteo; echo lat lon tz name admin1 country" --argument-names name timeout_sec
    set -l location_escaped (string escape --style url "$name")
    set -l geo_url "https://geocoding-api.open-meteo.com/v1/search?name=$location_escaped&count=1"
    set -l geo_data (curl -s -A "$tide_report_user_agent" --max-time $timeout_sec "$geo_url")
    if test $status -ne 0; or test -z "$geo_data"; or not __tide_report_openmeteo_ip_geo_response_valid "$geo_data"
        return 1
    end
    set -l lat (printf "%s" "$geo_data" | jq -r '.results[0].latitude // empty' 2>/dev/null)
    set -l lon (printf "%s" "$geo_data" | jq -r '.results[0].longitude // empty' 2>/dev/null)
    if test -z "$lat"; or test -z "$lon"
        return 1
    end
    set -l tz (printf "%s" "$geo_data" | jq -r '.results[0].timezone // "auto"' 2>/dev/null)
    set -l geo_name (printf "%s" "$geo_data" | jq -r '.results[0].name // empty' 2>/dev/null)
    set -l admin1 (printf "%s" "$geo_data" | jq -r '.results[0].admin1 // empty' 2>/dev/null)
    set -l country (printf "%s" "$geo_data" | jq -r '.results[0].country // empty' 2>/dev/null)
    echo "$lat"
    echo "$lon"
    echo "$tz"
    echo "$geo_name"
    echo "$admin1"
    echo "$country"
end

function __tide_report_openmeteo_resolve_location --description "Resolve lat, lon, and timezone for Open-Meteo requests" --argument-names location timeout_sec write_ip_cache
    set -l lat ""
    set -l lon ""
    set -l tz "auto"

    if set -q TIDE_REPORT_RESOLVED_LOCATION; and test -n "$TIDE_REPORT_RESOLVED_LOCATION"
        set -l parts (string split ',' -- $TIDE_REPORT_RESOLVED_LOCATION)
        if test (count $parts) -ge 2
            set lat (string trim -- $parts[1])
            set lon (string trim -- $parts[2])
        end
    else if test -z "$location"
        set -l ip_json (__tide_report_openmeteo_fetch_ip_geo "$timeout_sec" "lat,lon")
        if test $status -eq 0; and test -n "$ip_json"
            set lat (printf "%s" "$ip_json" | jq -r '.latitude // .lat // empty' 2>/dev/null)
            set lon (printf "%s" "$ip_json" | jq -r '.longitude // .lon // empty' 2>/dev/null)
            if test "$write_ip_cache" = true; and test -n "$lat"; and test -n "$lon"
                set -l ip_file "$HOME/.cache/tide-report/ip-location"
                mkdir -p (path dirname -- "$ip_file")
                printf "%s|%s\n" "$lat" "$lon" > "$ip_file"
            end
        end
    else if set parsed (__tide_report_openmeteo_parse_lat_lon "$location")
        set lat $parsed[1]
        set lon $parsed[2]
    else
        if not set geocoded (__tide_report_openmeteo_geocode "$location" "$timeout_sec")
            return 1
        end
        set lat $geocoded[1]
        set lon $geocoded[2]
        set tz $geocoded[3]
    end

    if test -z "$lat"; or test -z "$lon"
        return 1
    end

    echo "$lat"
    echo "$lon"
    echo "$tz"
end

function __tide_report_openmeteo_wizard_ip_line --description "Build wizard display line for detected IP location" --argument-names timeout_sec
    set -l ip_json (__tide_report_openmeteo_fetch_ip_geo "$timeout_sec" "lat,lon,city,regionName,country")
    if test $status -ne 0; or test -z "$ip_json"
        return 1
    end
    set -l lat (printf "%s" "$ip_json" | jq -r '.latitude // .lat // empty' 2>/dev/null)
    set -l lon (printf "%s" "$ip_json" | jq -r '.longitude // .lon // empty' 2>/dev/null)
    if test -z "$lat"; or test -z "$lon"
        return 1
    end
    set -l city (printf "%s" "$ip_json" | jq -r '.city // empty' 2>/dev/null)
    set -l region (printf "%s" "$ip_json" | jq -r '.region // .regionName // empty' 2>/dev/null)
    set -l country (printf "%s" "$ip_json" | jq -r '.country_name // .country // empty' 2>/dev/null)
    set -l parts $city $region $country
    printf "%s (%s, %s)\n" (string join ", " $parts) "$lat" "$lon"
end

function __tide_report_build_weather_normalized_json --description "Build normalized weather.json object via jq" --argument-names tc tf fc ff cc ct wk wm wd hu uv su sv
    set -l su_trim (string trim -- $su)
    set -l sv_trim (string trim -- $sv)
    jq -n \
        --argjson tc $tc --argjson tf $tf --argjson fc $fc --argjson ff $ff \
        --argjson cc $cc --arg ct "$ct" --argjson wk $wk --argjson wm $wm \
        --arg wd "$wd" --argjson hu $hu --argjson uv $uv \
        --arg su "$su_trim" --arg sv "$sv_trim" \
        '{temp_c:$tc,temp_f:$tf,feels_like_c:$fc,feels_like_f:$ff,condition_code:$cc,condition_text:$ct,wind_speed_kmh:$wk,wind_speed_mph:$wm,wind_dir_16:$wd,humidity:$hu,uv_index:$uv,sunrise_utc:(if $su=="" then null else ($su|tonumber) end),sunset_utc:(if $sv=="" then null else ($sv|tonumber) end)}'
end

function __tide_report_build_weather_normalized_json_from_wttr_extract --description "Build normalized weather.json from wttr j1 extract object" --argument-names extracted_json sunrise_utc sunset_utc
    printf "%s" "$extracted_json" | jq -c \
        --arg su "$sunrise_utc" --arg sv "$sunset_utc" \
        '{
            temp_c: (.tc | tonumber),
            temp_f: (.tf | tonumber),
            feels_like_c: (.fc | tonumber),
            feels_like_f: (.ff | tonumber),
            condition_code: (.cc | tonumber),
            condition_text: .ct,
            wind_speed_kmh: (.wk | tonumber),
            wind_speed_mph: (.wm | tonumber),
            wind_dir_16: .wd,
            humidity: (.hu | tonumber),
            uv_index: (.uv | tonumber),
            sunrise_utc: (if $su == "" then null else ($su | tonumber) end),
            sunset_utc: (if $sv == "" then null else ($sv | tonumber) end)
        }'
end
