source (dirname (dirname (status filename)))/../helpers/setup.fish
source "$REPO_ROOT/functions/_tide_item_github.fish"

set -l tmp (mktemp -d)
set -l cache "$tmp/repo.json"
set -g tide_report_github_unavailable_text "…"

@test "unavailable_display appends !auth when error sidecar says auth" (
    printf '%s\n' auth > "$cache.err"
    set -l text (__tide_report_github_unavailable_display "$cache" | string collect)
    string match -q '*!auth*' "$text"
    echo $status
) -eq 0

@test "unavailable_display stays generic when error sidecar is fetch or absent" (
    printf '%s\n' fetch > "$cache.err"
    set -l text_fetch (__tide_report_github_unavailable_display "$cache" | string collect)
    command rm -f "$cache.err"
    set -l text_none (__tide_report_github_unavailable_display "$cache" | string collect)
    not string match -q '*!auth*' "$text_fetch"; and not string match -q '*!auth*' "$text_none"
    echo $status
) -eq 0

command rm -rf "$tmp"
