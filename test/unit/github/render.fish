## Consolidated unit tests for GitHub render and fixture parse behavior.

source (dirname (dirname (status filename)))/../helpers/setup.fish

@test "render_github includes icon and stats" (
    set -l out (__tide_report_render_github 42 3 10 2 1 none | string collect)
    string match -q '**⭐42*3*👀10*2*1*' "$out"
    echo $status
) -eq 0

@test "parse_github with fixture invokes _tide_print_item" (
    set -l tmp (mktemp -d)
    set -l cache "$tmp/repo.json"
    cp "$REPO_ROOT/test/fixtures/github/repo.json" "$cache"
    __tide_report_test_reset_print_capture
    __tide_report_parse_github "$cache"
    set -l ok 1
    if test (count $_tide_print_item_calls) -lt 1
        set ok 0
    end
    command rm -rf "$tmp"
    echo $ok
) -eq 1

set -l out (__tide_report_render_github 42 3 0 0 0 pass | string collect)
set -l plain (string replace -ra '\e\[[0-9;]*m' '' -- "$out")

@test "render_github with pass: non-empty output" -n "$out"
@test "render_github with pass: contains ⭐42" (string match -q '*⭐42*' $plain; and echo 0; or echo 1) -eq 0
@test "render_github with pass: contains 3" (string match -q '*3*' $plain; and echo 0; or echo 1) -eq 0
@test "render_github with pass: contains pass icon" (string match -q '*✅*' $plain; and echo 0; or echo 1) -eq 0

set -l out_fail (__tide_report_render_github 1 0 0 0 0 fail | string collect)
set -l plain_fail (string replace -ra '\e\[[0-9;]*m' '' -- "$out_fail")
@test "render_github with fail: contains fail icon" (string match -q '*❌*' $plain_fail; and echo 0; or echo 1) -eq 0

set -l out_none (__tide_report_render_github 0 0 0 0 0 none | string collect)
@test "render_github all zeros and none: output is icon only or empty" (test -n "$out_none"; and echo 0; or echo 1) -eq 0
