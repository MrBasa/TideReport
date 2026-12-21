## Shared TideReport test setup.

set -l _setup_dir (status dirname)
if not string match -q '/*' -- "$_setup_dir"
    set -l _abs_setup (path resolve "$_setup_dir/setup.fish")
    source "$_abs_setup"
    return
end

set -g REPO_ROOT (pwd)
source (status dirname)/../../functions/_tide_report_defaults.fish

function _tide_print_item --description "Capture prompt item output for assertions"
    set -q _tide_print_item_calls; or set -g _tide_print_item_calls
    set -g _tide_print_item_calls $_tide_print_item_calls (string join " " $argv)
    set -g _tide_print_item_last_argv $argv
end

function __tide_report_test_reset_print_capture --description "Clear captured prompt output"
    set -e _tide_print_item_calls
    set -e _tide_print_item_last_argv
end

function __tide_report_test_set_cache_age --description "Set file mtime so cache age equals age_seconds (GNU and BSD touch)" --argument-names file age_seconds
    set -l now (command date +%s)
    set -l mtime (math $now - $age_seconds)
    if touch --version >/dev/null 2>&1
        touch -d "@$mtime" -- "$file"
    else
        touch -t (command date -r $mtime +%Y%m%d%H%M.%S) -- "$file"
    end
end

function __tide_report_test_source_items --description "Source common item and async functions"
    source (status dirname)/../../functions/_tide_report_cache_helpers.fish
    source (status dirname)/../../functions/_tide_report_lock_helpers.fish
    source (status dirname)/../../functions/_tide_report_time_helpers.fish
    source (status dirname)/../../functions/_tide_report_handle_async_weather.fish
    source (status dirname)/../../functions/_tide_report_handle_async_moon.fish
    source (status dirname)/../../functions/_tide_report_moon_math.fish
    source (status dirname)/../../functions/_tide_item_weather.fish
    source (status dirname)/../../functions/_tide_item_moon.fish
    source (status dirname)/../../functions/_tide_report_github_context.fish
    source (status dirname)/../../functions/_tide_report_github_parse.fish
    source (status dirname)/../../functions/_tide_report_github_fetch.fish
    source (status dirname)/../../functions/_tide_item_github.fish
    source (status dirname)/../../functions/_tide_report_tide_helpers.fish
    source (status dirname)/../../functions/_tide_item_tide.fish
end

__tide_report_set_if_missing g tide_report_log_expected 1
__tide_report_apply_defaults g white normal

set -q _tide_report_version; or set -g _tide_report_version "test"
set -q tide_report_user_agent; or set -g tide_report_user_agent "tide-report/test"

# Preserve compatibility with existing tests that assume setup preloads item functions.
__tide_report_test_source_items

# Provide no-op stubs for Fishtape helpers when not running under fishtape
# (e.g. static analysis in fish-lsp). Fishtape defines the real functions via
# --init-command before running each test file.
functions -q @test; or function @test --description "Fishtape assertion helper"
end
functions -q @echo; or function @echo --description "Fishtape diagnostic helper"
end

# Provide a no-op stub for _tide_report_warn_global_prompt_items in tests when the real
# implementation from conf.d/tide_report.fish has not been sourced. This prevents
# \"Unknown command\" errors (stderr noise) when install helpers call it.
functions -q _tide_report_warn_global_prompt_items; or function _tide_report_warn_global_prompt_items
end
