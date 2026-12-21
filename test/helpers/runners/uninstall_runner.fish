## Helper for uninstall tests: run in isolated fish with HOME and XDG_CONFIG_HOME set.
## Usage: env HOME=$tmp XDG_CONFIG_HOME=$tmp/.config fish test/helpers/runners/uninstall_runner.fish $test_name $repo_root
## The VS Code "Test" task uses scripts/run_tests_isolated.fish so universals are not written to your shell.
## Exits 0 if the requested test passes, 1 otherwise.

set -l test_name $argv[1]
set -l root $argv[2]
if test -z "$test_name"; or test -z "$root"
    echo "Usage: fish test/helpers/runners/uninstall_runner.fish <test_name> <repo_root>" >&2
    exit 2
end

set -U tide_left_prompt_items git github pwd
set -U tide_right_prompt_items "weather moon" time
set -U tide_report_user_agent test
set -U tide_weather_color white
set -U tide_report_weather_format "%c %t"
set -U tide_report_github_show_ci true
set -U tide_report_moon_provider wttr
mkdir -p $HOME/.cache/tide-report
touch $HOME/.cache/tide-report/foo

# Add plugin functions dir so _tide_report_do_install/_tide_report_do_uninstall can be autoloaded
set -g fish_function_path $root/functions $fish_function_path

source (status dirname)/../../../conf.d/tide_report.fish
# Preload prompt item entry points so uninstall must erase them from the session.
for _item in github weather moon tide
    functions -q _tide_item_$_item; or source "$root/functions/_tide_item_$_item.fish"
end
# Tide core must survive uninstall (regression: piped string match -r erased `tide`).
set -l tide_stub_path $HOME/.config/fish/functions/tide.fish
if test -f $tide_stub_path
    source "$tide_stub_path"
else
    function tide --description "Stub tide command for uninstall regression test"
        echo tide-stub
    end
end
_tide_report_uninstall

switch $test_name
    case "prompt_items"
        if contains -- github $tide_left_prompt_items; exit 1; end
        if contains -- weather $tide_right_prompt_items; exit 1; end
        if contains -- moon $tide_right_prompt_items; exit 1; end
        if contains -- "weather moon" $tide_right_prompt_items; exit 1; end
        if not contains -- git $tide_left_prompt_items; exit 1; end
        if not contains -- pwd $tide_left_prompt_items; exit 1; end
        if not contains -- time $tide_right_prompt_items; exit 1; end
    case "universals"
        if set -q tide_report_user_agent; exit 1; end
        if set -q tide_weather_color; exit 1; end
        if set -q tide_report_weather_format; exit 1; end
        if set -q tide_report_github_show_ci; exit 1; end
        if set -q tide_report_moon_provider; exit 1; end
    case "cache"
        if test -d $HOME/.cache/tide-report; exit 1; end
    case "functions"
        if functions -q _tide_report_uninstall; exit 1; end
        if functions -q _tide_report_install; exit 1; end
        if functions -q _tide_report_apply_prompt_items; exit 1; end
        if functions -q _tide_item_github; exit 1; end
        if functions -q _tide_item_weather; exit 1; end
        if functions -q _tide_item_moon; exit 1; end
        if functions -q _tide_item_tide; exit 1; end
        if not functions -q tide; exit 1; end
    case "*"
        echo "Unknown test: $test_name" >&2
        exit 2
end
exit 0
