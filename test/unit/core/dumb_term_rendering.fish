## Regression: TERM=dumb produces empty set_color output; ensure text never vanishes via Cartesian product.

source (dirname (dirname (status filename)))/../helpers/setup.fish

set -l tmp (mktemp -d)
set -g HOME "$tmp/home"
mkdir -p "$HOME/.cache/tide-report/github" "$tmp/repo/.git"
printf "[remote \"origin\"]\n\turl = https://github.com/octocat/hello-world.git\n" > "$tmp/repo/.git/config"
printf "ref: refs/heads/main\n" > "$tmp/repo/.git/HEAD"

set -l saved_term "$TERM"
set -lx TERM dumb
set -g tide_report_tide_station_id 8443970
set -g tide_report_weather_format "%c %t %d%w"
set -g tide_report_units m
set -g tide_report_moon_provider local
set -g tide_report_github_show_ci true

@test "TERM=dumb renders non-empty weather valid and unavailable text" (
    set -l cache "$HOME/.cache/tide-report/weather.json"
    command rm -f "$cache" "$cache.fields"
    __tide_report_test_reset_print_capture
    _tide_item_weather
    set -l unavail "$_tide_print_item_last_argv[2]"

    cp "$REPO_ROOT/test/fixtures/weather/openmeteo.json" "$cache"
    printf "12\t54\t10\t50\t113\t15\t9\tN\t72\t2\t1727692200\t1727732700\tClear\n" > "$cache.fields"
    __tide_report_test_reset_print_capture
    _tide_item_weather
    set -l valid "$_tide_print_item_last_argv[2]"

    string match -q '*🌦️…*' "$unavail"
    and string match -q '*+12°*' "$valid"
    echo $status
) -eq 0

@test "TERM=dumb renders non-empty moon valid and unavailable text" (
    set -l cache "$HOME/.cache/tide-report/moon.json"
    echo '{"phase":"Full Moon"}' > "$cache"
    __tide_report_test_reset_print_capture
    _tide_item_moon
    set -l valid "$_tide_print_item_last_argv[2]"

    echo '{"phase":""}' > "$cache"
    __tide_report_test_reset_print_capture
    __tide_report_parse_moon "$cache"
    set -l unavail "$_tide_print_item_last_argv[2]"

    string match -q '*🌕*' "$valid"
    and string match -q '*🌙…*' "$unavail"
    echo $status
) -eq 0

@test "TERM=dumb renders non-empty tide valid and unavailable text" (
    set -l cache "$HOME/.cache/tide-report/tide.json"
    command rm -f "$cache" "$cache.schedule"
    __tide_report_test_reset_print_capture
    _tide_item_tide
    set -l unavail "$_tide_print_item_last_argv[2]"

    cp "$REPO_ROOT/test/fixtures/tide/predictions.json" "$cache"
    set -l future_epoch (math (command date +%s) + 3600)
    set -l tz_tag ""
    set -q TZ; and set tz_tag "$TZ"
    printf "%%H:%%M|%s\n%s\tH\t3.2\t14:30\n" "$tz_tag" "$future_epoch" > "$cache.schedule"
    __tide_report_test_reset_print_capture
    _tide_item_tide
    set -l valid "$_tide_print_item_last_argv[2]"

    string match -q '*🌊…*' "$unavail"
    and string match -q '*14:30*' "$valid"
    echo $status
) -eq 0

@test "TERM=dumb renders non-empty github valid and unavailable text" (
    set -l saved_pwd "$PWD"
    set -e __tide_report_github_context_pwd
    cd "$tmp/repo"
    set -l cache "$HOME/.cache/tide-report/github/octocat-hello-world.json"
    command rm -f "$cache" "$cache.stats"
    __tide_report_test_reset_print_capture
    _tide_item_github
    set -l unavail "$_tide_print_item_last_argv[2]"

    cp "$REPO_ROOT/test/fixtures/github/repo.json" "$cache"
    printf "42 3 10 2 1\n" > "$cache.stats"
    __tide_report_test_reset_print_capture
    _tide_item_github
    set -l valid "$_tide_print_item_last_argv[2]"
    cd "$saved_pwd"

    string match -q '*…*' "$unavail"
    and string match -q '*42*' "$valid"
    echo $status
) -eq 0

set -lx TERM "$saved_term"
command rm -rf "$tmp"
