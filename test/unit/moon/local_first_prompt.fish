## Unit: first-prompt local moon computes synchronously and releases lock immediately.

source (dirname (dirname (status filename)))/../helpers/setup.fish

set -l tmp (mktemp -d)
set -g HOME "$tmp/home"
mkdir -p "$HOME/.cache/tide-report"
set -g tide_report_moon_provider local

@test "first prompt local moon renders moon emoji immediately and leaves no lock" (
    command rm -f "$HOME/.cache/tide-report/moon.json"
    command rm -rf "$HOME/.cache/tide-report/locks/moon.lock"
    __tide_report_test_reset_print_capture
    _tide_item_moon
    set -l rendered "$_tide_print_item_last_argv[2]"
    not test -d "$HOME/.cache/tide-report/locks/moon.lock"
    and test -f "$HOME/.cache/tide-report/moon.json"
    and not string match -q '*🌙…*' "$rendered"
    and string match -qr '[🌑🌒🌓🌔🌕🌖🌗🌘]' "$rendered"
    echo $status
) -eq 0

command rm -rf "$tmp"
