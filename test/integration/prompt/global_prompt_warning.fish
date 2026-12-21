## Integration: warning for global prompt variable shadowing.

set -l tmp (mktemp -d)
set -g HOME "$tmp/home"
mkdir -p "$HOME"
source (dirname (dirname (status filename)))/../helpers/setup.fish
source "$REPO_ROOT/functions/_tide_report_prompt_helpers.fish"

@test "warn_global_prompt_items emits guidance when globals are set" (
    set -g tide_left_prompt_items git
    set -l out (_tide_report_warn_global_prompt_items "git github" "time" | string collect)
    set -l plain (string replace -ra '\e\[[0-9;]*m' '' -- "$out")
    string match -q '*tide_left_prompt_items*' "$plain"
    and string match -q '*config.fish*' "$plain"
    and string match -q '*tide reload*' "$plain"
    echo $status
) -eq 0

@test "warn_global_prompt_items is quiet without globals" (
    set -e tide_left_prompt_items
    set -e tide_right_prompt_items
    set -l out (_tide_report_warn_global_prompt_items "git" "time" | string collect)
    test -z "$out"
    echo $status
) -eq 0

command rm -rf "$tmp"
