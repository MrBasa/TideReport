## Critical install behavior: defaults and prompt-item insertion paths.

source (dirname (dirname (status filename)))/../helpers/setup.fish

function _install_test_run --argument-names test_name
    set -l root $REPO_ROOT
    set -l runner $root/test/helpers/runners/install_runner.fish
    set -l home (mktemp -d)
    mkdir -p $home/.config/fish
    env HOME=$home XDG_CONFIG_HOME=$home/.config fish $runner $test_name $root >/dev/null 2>&1
    set -l st $status
    command rm -rf $home
    return $st
end

function _install_wizard_run --argument-names test_name
    set -l responses $argv[2..-1]
    set -l root $REPO_ROOT
    set -l runner $root/test/helpers/runners/install_runner.fish
    set -l home (mktemp -d)
    mkdir -p $home/.config/fish
    printf '%s\n' $responses | env HOME=$home XDG_CONFIG_HOME=$home/.config TERM=dumb fish --no-config -i $runner $test_name $root >/dev/null 2>&1
    set -l st $status
    command rm -rf $home
    return $st
end

@test "critical install path keeps existing prompt items when already present" (
    _install_test_run load
    echo $status
) -eq 0

@test "critical install path adds default github/weather/moon items" (
    _install_test_run default_items
    echo $status
) -eq 0

@test "install wizard explains IP-based weather auto-detect" (
    set -gx TIDE_REPORT_TEST_CURL_IP_RESPONSE '{"lat":47.61,"lon":-122.33,"city":"Seattle","regionName":"Washington","country":"United States"}'
    # install? Y, units Enter, theme Enter, github n, weather Y, fmt Enter, keep old loc n, use IP Y, moon n, tide n, save Y
    set -l responses "" "" "" "n" "" "" "n" "" "n" "n" ""
    _install_wizard_run wizard_ip_auto $responses
    set -e TIDE_REPORT_TEST_CURL_IP_RESPONSE
    echo $status
) -eq 0

@test "install wizard can pin weather to a fixed location" (
    set -gx TIDE_REPORT_TEST_CURL_IP_RESPONSE '{"lat":47.61,"lon":-122.33,"city":"Seattle","regionName":"Washington","country":"United States"}'
    set -gx TIDE_REPORT_TEST_CURL_GEOCODE_RESPONSE '{"results":[{"latitude":47.61,"longitude":-122.33,"name":"Seattle","admin1":"Washington","country":"United States","timezone":"America/Los_Angeles"}]}'
    set -gx TIDE_REPORT_TEST_CURL_FORECAST_RESPONSE '{"current":{"temperature_2m":11}}'
    # install? Y, units Enter, theme Enter, github n, weather Y, fmt Enter, keep old loc n, use IP n, Seattle, save loc Y, moon n, tide n, save Y
    set -l responses "" "" "" "n" "" "" "n" "n" "Seattle" "" "n" "n" ""
    _install_wizard_run wizard_fixed_location $responses
    set -e TIDE_REPORT_TEST_CURL_IP_RESPONSE
    set -e TIDE_REPORT_TEST_CURL_GEOCODE_RESPONSE
    set -e TIDE_REPORT_TEST_CURL_FORECAST_RESPONSE
    echo $status
) -eq 0

@test "sync_prompt_items removes deselected TideReport items while preserving other items" (
    source "$REPO_ROOT/functions/_tide_report_prompt_helpers.fish"
    set -U tide_left_prompt_items os pwd git github
    set -U tide_right_prompt_items status weather moon tide time
    _tide_report_sync_prompt_items "" "weather moon"
    not contains -- github $tide_left_prompt_items
    and contains -- git $tide_left_prompt_items
    and not contains -- tide $tide_right_prompt_items
    and contains -- weather $tide_right_prompt_items
    and contains -- moon $tide_right_prompt_items
    and contains -- time $tide_right_prompt_items
    echo $status
) -eq 0

@test "install wizard falls back to IP auto-detect after repeated invalid fixed locations" (
    set -gx TIDE_REPORT_TEST_CURL_IP_RESPONSE '{"lat":47.61,"lon":-122.33,"city":"Seattle","regionName":"Washington","country":"United States"}'
    set -gx TIDE_REPORT_TEST_CURL_GEOCODE_RESPONSE '{"results":[]}'
    # install? Y, units Enter, theme Enter, github n, weather Y, fmt Enter, keep old loc n, use IP n, 3x Atlantis, moon n, tide n, save Y
    set -l responses "" "" "" "n" "" "" "n" "n" "Atlantis" "Atlantis" "Atlantis" "n" "n" ""
    _install_wizard_run wizard_ip_fallback $responses
    set -e TIDE_REPORT_TEST_CURL_IP_RESPONSE
    set -e TIDE_REPORT_TEST_CURL_GEOCODE_RESPONSE
    echo $status
) -eq 0

@test "install wizard applies nerd theme and custom NOAA tide station settings" (
    # install? Y, units Enter, theme 2(nerd), github Y, CI Y, weather n, moon n, tide Y, station 9414290, show level n, save Y
    set -l responses "" "" "2" "" "" "n" "n" "y" "9414290" "n" ""
    _install_wizard_run wizard_nerd_theme_and_tide $responses
    echo $status
) -eq 0

@test "configure quick-edit menu changes icon theme without resetting other settings" (
    # menu 2(theme), pick 2(nerd), save(s), confirm Y
    set -l responses "2" "2" "s" ""
    _install_wizard_run wizard_configure_quick_edit $responses
    echo $status
) -eq 0

@test "configure quick-edit menu cancel leaves existing universals untouched" (
    # menu 1(units), pick 1(metric), cancel(q)
    set -l responses "1" "1" "q"
    _install_wizard_run wizard_configure_cancel $responses
    echo $status
) -eq 0

@test "install wizard preserves existing settings on Enter-to-keep" (
    # install? Y, units Enter, theme Enter, github Y, CI Enter, weather Y, fmt Enter, keep loc Y, moon Y, provider Enter, tide Enter(n), save Y
    set -l responses "" "" "" "" "" "" "" "" "" "" "" ""
    _install_wizard_run wizard_state_aware_keep $responses
    echo $status
) -eq 0
