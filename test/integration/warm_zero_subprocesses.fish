## Integration: warm-cache prompt renders spawn zero external commands (date, jq, git, gh, curl).

source (dirname (dirname (status filename)))/helpers/setup.fish

set -l tmp (mktemp -d)
set -g HOME "$tmp/home"
set -l spy_bin "$tmp/spy_bin"
set -l calls_log "$tmp/calls.log"
mkdir -p "$HOME/.cache/tide-report/github" "$spy_bin" "$tmp/repo/.git"
printf "[remote \"origin\"]\n\turl = https://github.com/octocat/hello-world.git\n" > "$tmp/repo/.git/config"
printf "ref: refs/heads/main\n" > "$tmp/repo/.git/HEAD"

for cmd in date jq git gh curl
    printf '#!/bin/sh\necho %s >> %s\nexit 1\n' "$cmd" "$calls_log" > "$spy_bin/$cmd"
    chmod +x "$spy_bin/$cmd"
end

set -g tide_report_weather_format "%c %t %d%w"
set -g tide_report_units m
set -g tide_report_moon_provider local
set -g tide_report_tide_station_id 8443970
set -g tide_report_github_show_ci true
set -g tide_report_github_refresh_seconds 300
set -g tide_report_github_ci_refresh_seconds 300
set -g tide_report_weather_refresh_seconds 300
set -g tide_report_weather_expire_seconds 900
set -g tide_report_moon_refresh_seconds 14400
set -g tide_report_moon_expire_seconds 28800
set -g tide_report_tide_refresh_seconds 14400
set -g tide_report_tide_expire_seconds 28800

cp "$REPO_ROOT/test/fixtures/weather/openmeteo.json" "$HOME/.cache/tide-report/weather.json"
printf "12\t54\t10\t50\t113\t15\t9\tN\t72\t2\t1727692200\t1727732700\tClear\n" > "$HOME/.cache/tide-report/weather.json.fields"
echo '{"phase":"Full Moon"}' > "$HOME/.cache/tide-report/moon.json"
cp "$REPO_ROOT/test/fixtures/tide/predictions.json" "$HOME/.cache/tide-report/tide.json"
set -l future_epoch (math (command date +%s) + 3600)
set -l tz_tag ""
set -q TZ; and set tz_tag "$TZ"
printf "%%H:%%M|%s\n%s\tH\t3.2\t14:30\n" "$tz_tag" "$future_epoch" > "$HOME/.cache/tide-report/tide.json.schedule"
cp "$REPO_ROOT/test/fixtures/github/repo.json" "$HOME/.cache/tide-report/github/octocat-hello-world.json"
printf "42 3 10 2 1\n" > "$HOME/.cache/tide-report/github/octocat-hello-world.json.stats"
printf '[{"status":"completed","conclusion":"success"}]\n' > "$HOME/.cache/tide-report/github/octocat-hello-world-main-ci.json"
printf "pass\n" > "$HOME/.cache/tide-report/github/octocat-hello-world-main-ci.json.state"

@test "warm prompt renders perform zero external forks across all items and non-git cwd" (
    set -l saved_pwd "$PWD"
    set -l saved_path $PATH
    set -gx PATH "$spy_bin" $saved_path
    printf "" > "$calls_log"

    set -e __tide_report_github_context_pwd
    cd "$tmp/repo"
    _tide_item_weather
    _tide_item_moon
    _tide_item_tide
    _tide_item_github

    cd /tmp
    _tide_item_github
    _tide_item_github

    set -gx PATH $saved_path
    cd "$saved_pwd"
    set -l count (wc -l < "$calls_log" | string trim)
    test "$count" = 0
    echo $status
) -eq 0

command rm -rf "$tmp"
