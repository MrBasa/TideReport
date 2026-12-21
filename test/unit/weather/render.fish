## Consolidated unit tests for weather helpers, renderer, and parser.

source (dirname (dirname (status filename)))/../helpers/setup.fish

set -g tide_report_weather_format "%c %t %d%w"
set -l out (__tide_report_render_weather "+22°" "+21°" "☀️" "Clear" "12km/h" "󰁆" "65%" "" "" "" | string collect)
set -l plain (string replace -ra '\e\[[0-9;]*m' '' -- "$out")

@test "render_weather medium: non-empty output" -n "$out"
@test "render_weather medium: contains temp" (string match -q '*+22°*' $plain; and echo 0; or echo 1) -eq 0
@test "render_weather medium: contains emoji" (string match -q '*☀️*' $plain; and echo 0; or echo 1) -eq 0
@test "render_weather medium: contains wind" (string match -q '*12km/h*' $plain; and echo 0; or echo 1) -eq 0
@test "render_weather medium: contains wind arrow" (string match -q '*󰁆*' $plain; and echo 0; or echo 1) -eq 0

set -g tide_report_weather_format "%c %t"
set -l out_concise (__tide_report_render_weather "+15°" "" "🌤️" "" "" "" "" "" "" "" | string collect)
set -l plain_concise (string replace -ra '\e\[[0-9;]*m' '' -- "$out_concise")
@test "render_weather concise: contains temp and emoji" (string match -q '*+15°*' $plain_concise; and string match -q '*🌤️*' $plain_concise; and echo 0; or echo 1) -eq 0

@test "weather code 113 returns sun emoji" (__tide_report_get_weather_emoji 113) = "☀️"
@test "weather code 119 returns cloud emoji" (__tide_report_get_weather_emoji 119) = "☁️"
@test "weather code 122 returns overcast emoji" (__tide_report_get_weather_emoji 122) = "🌥️"
@test "weather code 999 returns unknown emoji" (__tide_report_get_weather_emoji 999) = "❓"

@test "wind N returns down arrow" (
    set -g tide_report_use_nerd_font true
    __tide_report_get_wind_arrow "N"
) = "󰁆"
@test "wind S returns up arrow" (
    set -g tide_report_use_nerd_font true
    __tide_report_get_wind_arrow "S"
) = "󰁞"
@test "wind W returns right arrow" (
    set -g tide_report_use_nerd_font true
    __tide_report_get_wind_arrow "W"
) = "󰁕"
@test "wind SW returns NE arrow" (
    set -g tide_report_use_nerd_font true
    __tide_report_get_wind_arrow "SW"
) = "󰧆"
@test "wind N falls back to unicode arrow without nerd font" (
    set -g tide_report_use_nerd_font false
    __tide_report_get_wind_arrow "N"
) = "↓"
@test "wind invalid returns empty" (__tide_report_get_wind_arrow "INVALID") = ""

@test "gnu_date_cmd returns empty or gdate/date" (
    set -l c (__tide_report_gnu_date_cmd | string collect)
    test -z "$c"; or string match -q -r "^(gdate|date)\$" "$c"
    echo $status
) -eq 0
@test "format_wttr_time returns something for valid input" -n (__tide_report_format_wttr_time "07:30 AM" "%H:%M")
@test "format_wttr_time returns empty for empty input" -z (__tide_report_format_wttr_time "" "%H:%M")
@test "format_unix_time returns something for valid epoch" -n (__tide_report_format_unix_time "1727692200" "%H:%M")
@test "format_unix_time returns empty for empty input" -z (__tide_report_format_unix_time "" "%H:%M")
@test "format_unix_time returns empty for null input" -z (__tide_report_format_unix_time "null" "%H:%M")
@test "time_string_to_unix returns empty for empty input" -z (__tide_report_time_string_to_unix "")
@test "time_string_to_unix returns numeric epoch for valid input" (
    set -l out (__tide_report_time_string_to_unix "07:30 AM" | string collect)
    string match -q -r '^[0-9]+$' "$out"
    echo $status
) -eq 0
@test "time_string_to_unix returns empty for malformed input" (
    set -l out (__tide_report_time_string_to_unix "not-a-time" | string collect)
    test -z "$out"
    echo $status
) -eq 0

@test "parse_weather prints parsed weather for metric units" (
    set -l tmp (mktemp -d)
    set -l cache "$tmp/weather.json"
    cp "$REPO_ROOT/test/fixtures/weather/openmeteo.json" "$cache"
    set -g tide_report_units m
    set -g tide_report_weather_format "%c %t %w"
    __tide_report_test_reset_print_capture
    __tide_report_parse_weather "$cache"
    set -l payload "$_tide_print_item_last_argv[2]"
    command rm -rf "$tmp"
    test -n "$payload"; and string match -q -r '[-+]?[0-9]+°' "$payload"; and string match -q '*km/h*' "$payload"
    echo $status
) -eq 0

@test "parse_weather switches wind units for uscs mode" (
    set -l tmp (mktemp -d)
    set -l cache "$tmp/weather.json"
    cp "$REPO_ROOT/test/fixtures/weather/openmeteo.json" "$cache"
    set -g tide_report_units u
    set -g tide_report_weather_format "%c %t %w"
    __tide_report_test_reset_print_capture
    __tide_report_parse_weather "$cache"
    set -l payload "$_tide_print_item_last_argv[2]"
    command rm -rf "$tmp"
    string match -q '*mph*' "$payload"
    echo $status
) -eq 0

@test "parse_weather prints unavailable text when temp is missing" (
    set -l tmp (mktemp -d)
    set -l cache "$tmp/weather_bad.json"
    printf '%s\n' '{"temp_c":null}' > "$cache"
    set -g tide_report_units m
    __tide_report_test_reset_print_capture
    __tide_report_parse_weather "$cache"
    set -l item_name "$_tide_print_item_last_argv[1]"
    command rm -rf "$tmp"
    test "$item_name" = "weather"
    echo $status
) -eq 0
