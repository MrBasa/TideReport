# @fish-lsp-disable 7001 -- Fishtape injects @test via --init-command (test skips setup.fish intentionally)
set -l tmp (mktemp -d)
set -g HOME "$tmp/home"
mkdir -p "$HOME"

set -e -U tide_report_user_agent 2>/dev/null
set -e -U tide_report_log_expected 2>/dev/null
set -e -g tide_report_user_agent 2>/dev/null
set -e -g tide_report_log_expected 2>/dev/null

source (status dirname)/../../../conf.d/tide_report.fish

@test "conf init sets plugin version" -n "$_tide_report_version"
@test "conf init does not write universal variables on shell startup" (
    not set -q -U tide_report_user_agent
    and not set -q -U tide_report_log_expected
    echo $status
) -eq 0
@test "conf init installs event handlers" (
    functions -q _tide_report_install; and functions -q _tide_report_update; and functions -q _tide_report_uninstall
    echo $status
) -eq 0

source (status dirname)/../../../functions/_tide_report_defaults.fish
set -e tide_report_user_agent
set -e tide_report_log_expected
set -e tide_report_service_timeout_millis
set -e tide_report_weather_provider
set -e tide_report_units
set -e tide_report_weather_refresh_seconds
set -e tide_report_weather_expire_seconds
set -e tide_report_moon_provider
set -e tide_report_github_refresh_seconds
set -e tide_report_github_ci_refresh_seconds
set -e tide_report_tide_station_id
__tide_report_apply_defaults g white normal

@test "defaults set plugin user-agent and log_expected" (
    test -n "$tide_report_user_agent"; and test "$tide_report_log_expected" = 1
    echo $status
) -eq 0
@test "defaults match README tide_report_service_timeout_millis" "$tide_report_service_timeout_millis" = 6000
@test "defaults match README tide_report_weather_provider" "$tide_report_weather_provider" = openmeteo
@test "defaults match README tide_report_units" "$tide_report_units" = m
@test "defaults match README tide_report_weather_refresh_seconds" "$tide_report_weather_refresh_seconds" = 300
@test "defaults match README tide_report_weather_expire_seconds" "$tide_report_weather_expire_seconds" = 900
@test "defaults match README tide_report_moon_provider" "$tide_report_moon_provider" = local
@test "defaults match README tide_report_github_refresh_seconds" "$tide_report_github_refresh_seconds" = 30
@test "defaults match README tide_report_github_ci_refresh_seconds" "$tide_report_github_ci_refresh_seconds" = 60
@test "defaults match README tide_report_tide_station_id" "$tide_report_tide_station_id" = 8443970

command rm -rf "$tmp"
