## Consolidated unit tests for tide renderer and fixture parser.

source (dirname (dirname (status filename)))/../helpers/setup.fish

set -l out_high (__tide_report_render_tide H "14:30" 3.2 true | string collect)
set -l plain_high (string replace -ra '\e\[[0-9;]*m' '' -- "$out_high")

@test "render_tide high: non-empty output" -n "$out_high"
@test "render_tide high: contains time 14:30" (string match -q '*14:30*' $plain_high; and echo 0; or echo 1) -eq 0
@test "render_tide high: contains level 3.2m" (string match -q '*3.2m*' $plain_high; and echo 0; or echo 1) -eq 0

set -l out_low (__tide_report_render_tide L "06:15" 1.0 true | string collect)
set -l plain_low (string replace -ra '\e\[[0-9;]*m' '' -- "$out_low")
@test "render_tide low: contains time 06:15" (string match -q '*06:15*' $plain_low; and echo 0; or echo 1) -eq 0
@test "render_tide low: contains level in meters" (string match -q '*1m*' $plain_low; or string match -q '*1.0m*' $plain_low; and echo 0; or echo 1) -eq 0

set -l out_no_level (__tide_report_render_tide H "12:00" 2.5 false | string collect)
set -l plain_no (string replace -ra '\e\[[0-9;]*m' '' -- "$out_no_level")
@test "render_tide show_level false: no meter suffix" (string match -q '*2.5m*' $plain_no; and echo 1; or echo 0) -eq 0

set -g tide_time_format "%H:%M"
set -g tide_report_tide_symbol_high "󰁞"
set -g tide_report_tide_symbol_low "󰁆"
set -q tide_tide_color || set -g tide_tide_color 0087AF
set -q tide_report_tide_show_level || set -g tide_report_tide_show_level "true"

set -l now (command date +%s)
set -l gnu_date_cmd (__tide_report_gnu_date_cmd)
set -l out (__tide_report_parse_tide $now "$REPO_ROOT/test/fixtures/tide/predictions.json" "$gnu_date_cmd")

@test "parse_tide with fixture returns non-empty output" -n "$out"
@test "parse_tide output contains tide symbol or time" (
    string match -q "*󰁞*" "$out"; or string match -q "*󰁆*" "$out"; or string match -q -r "[0-9]{1,2}:[0-9]{2}" "$out"
    echo $status
) -eq 0
@test "parse_tide output contains time-like pattern" (
    string match -q -r "[0-9]{1,2}:[0-9]{2}" "$out"
    echo $status
) -eq 0
