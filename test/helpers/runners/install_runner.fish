## Helper for install tests: run in isolated fish with HOME and XDG_CONFIG_HOME set.
## Usage: env HOME=$tmp XDG_CONFIG_HOME=$tmp/.config fish test/helpers/runners/install_runner.fish $test_name $repo_root
## The VS Code "Test" task uses scripts/run_tests_isolated.fish so universals are not written to your shell.
## Exits 0 if the requested test passes, 1 otherwise.

set -l test_name $argv[1]
set -l root $argv[2]
if test -z "$test_name"; or test -z "$root"
    echo "Usage: fish test/helpers/runners/install_runner.fish <test_name> <repo_root>" >&2
    exit 2
end

# Seed Tide colors so install previews can render in isolated test shells.
set -g tide_time_color white
set -g tide_time_bg_color normal

# Add plugin functions dir so _tide_report_do_install can be autoloaded
set -g fish_function_path $root/functions $fish_function_path
set -g REPO_ROOT $root
source (status dirname)/../setup.fish

source (status dirname)/../../../conf.d/tide_report.fish

function _install_test_prepare_wizard --argument-names root
    set -l fakebin $root/test/helpers/fake_bin
    set -gx PATH "$fakebin" $PATH
    # Clear -g defaults applied by test/helpers/setup.fish so -U writes from the wizard are visible.
    for v in (set -g --names | string match -r '^tide_report_')
        test "$v" = tide_report_user_agent; and continue
        test "$v" = tide_report_log_expected; and continue
        set -e -g $v
    end
    set -U tide_left_prompt_items git pwd
    set -U tide_right_prompt_items time
    set -U tide_report_weather_location "OldTown"
end

switch $test_name
    case "load"
        # Non-interactive: set items so we take the "already present" path and exit quickly
        set -U tide_left_prompt_items git pwd
        set -U tide_right_prompt_items time
        # This triggers load of _tide_report_do_install and runs the install logic
        emit tide_report_install
    case "default_items"
        # Non-interactive: items set but no TideReport items -> _tide_report_ensure_prompt_items adds github, weather, moon
        set -U tide_left_prompt_items git pwd
        set -U tide_right_prompt_items time
        emit tide_report_install
        # Verify default items were added
        if not contains -- github $tide_left_prompt_items; exit 1; end
        if not contains -- weather $tide_right_prompt_items; exit 1; end
        if not contains -- moon $tide_right_prompt_items; exit 1; end
        # Verify key defaults are initialized
        if test "$tide_report_weather_provider" != "openmeteo"; exit 1; end
        if test "$tide_report_moon_provider" != "local"; exit 1; end
        if test "$tide_report_units" != "m"; exit 1; end
    case "wizard_ip_auto"
        _install_test_prepare_wizard "$root"
        emit tide_report_install
        if not contains -- weather $tide_right_prompt_items; exit 1; end
        if test -n "$tide_report_weather_location"; exit 1; end
    case "wizard_fixed_location"
        _install_test_prepare_wizard "$root"
        emit tide_report_install
        if not contains -- weather $tide_right_prompt_items; exit 1; end
        if test "$tide_report_weather_location" != "Seattle"; exit 1; end
    case "wizard_ip_fallback"
        _install_test_prepare_wizard "$root"
        emit tide_report_install
        if not contains -- weather $tide_right_prompt_items; exit 1; end
        if test -n "$tide_report_weather_location"; exit 1; end
    case "wizard_nerd_theme_and_tide"
        _install_test_prepare_wizard "$root"
        set -gx TIDE_REPORT_TEST_SKIP_DOCTOR_NETWORK 1
        emit tide_report_install
        if test "$tide_report_icon_theme" != nerd; exit 1; end
        if test "$tide_report_github_icon_issues" != "󰃤"; exit 1; end
        if test "$tide_report_github_icon_stars" != ""; exit 1; end
        if not contains -- tide $tide_right_prompt_items; exit 1; end
        if test "$tide_report_tide_station_id" != "9414290"; exit 1; end
        if test "$tide_report_tide_show_level" != false; exit 1; end
    case "wizard_configure_quick_edit"
        _install_test_prepare_wizard "$root"
        set -U tide_report_units u
        set -U tide_report_icon_theme hybrid
        set -U tide_report_weather_location "Portland"
        set -U tide_right_prompt_items weather moon time
        set -U tide_left_prompt_items git github pwd
        _tide_report_run_wizard white normal configure
        if test "$tide_report_units" != u; exit 1; end
        if test "$tide_report_icon_theme" != nerd; exit 1; end
        if test "$tide_report_weather_location" != "Portland"; exit 1; end
    case "wizard_configure_cancel"
        _install_test_prepare_wizard "$root"
        set -U tide_report_units u
        set -U tide_report_icon_theme hybrid
        set -U tide_report_weather_location "Portland"
        _tide_report_run_wizard white normal configure
        if test "$tide_report_units" != u; exit 1; end
        if test "$tide_report_icon_theme" != hybrid; exit 1; end
        if test "$tide_report_weather_location" != "Portland"; exit 1; end
    case "wizard_state_aware_keep"
        _install_test_prepare_wizard "$root"
        set -U tide_report_units u
        set -U tide_report_icon_theme unicode
        set -U tide_report_weather_location "Denver"
        set -U tide_left_prompt_items git github pwd
        set -U tide_right_prompt_items weather moon time
        emit tide_report_install
        if test "$tide_report_units" != u; exit 1; end
        if test "$tide_report_icon_theme" != unicode; exit 1; end
        if test "$tide_report_weather_location" != "Denver"; exit 1; end
    case "*"
        echo "Unknown test: $test_name" >&2
        exit 2
end
exit 0
