## Integration: install preview helper emits expected deterministic tokens without leaking globals.

set -l tmp (mktemp -d)
set -g HOME "$tmp/home"
mkdir -p "$HOME"
source (dirname (dirname (status filename)))/../helpers/setup.fish
source "$REPO_ROOT/functions/_tide_report_prompt_helpers.fish"

@test "install_show_preview github emits segment tokens" (
    set -l out (_tide_report_install_show_preview github medium normal 2>/dev/null | string collect)
    set -l plain (string replace -ra '\e\[[0-9;]*m' '' -- "$out")
    string match -q '*86*' "$plain"
    and string match -q '*75*' "$plain"
    and string match -q '*42*' "$plain"
    echo $status
) -eq 0

@test "install_show_preview weather supports concise medium detailed without leaking format" (
    set -e -g tide_report_weather_format 2>/dev/null
    set -g tide_report_units m
    set -l concise (_tide_report_install_show_preview weather concise normal 2>/dev/null | string collect)
    set -l medium (_tide_report_install_show_preview weather medium normal 2>/dev/null | string collect)
    set -l detailed (_tide_report_install_show_preview weather detailed normal 2>/dev/null | string collect)
    not set -q -g tide_report_weather_format
    and string match -q '*+22°*' "$concise"
    and string match -q '*km/h*' "$medium"
    and string match -q '*65%*' "$detailed"
    echo $status
) -eq 0

@test "install_show_preview moon and tide emit expected tokens" (
    set -l moon_out (_tide_report_install_show_preview moon "" normal 2>/dev/null | string collect)
    set -l tide_out (_tide_report_install_show_preview tide "" normal 2>/dev/null | string collect)
    string match -q '*🌕*' "$moon_out"
    and string match -q '*🌊*' "$tide_out"
    and string match -q '*14:30*' "$tide_out"
    echo $status
) -eq 0

@test "install_show_preview all contains mixed item tokens" (
    set -g tide_report_units m
    set -l out (_tide_report_install_show_preview all medium normal 2>/dev/null | string collect)
    set -l plain (string replace -ra '\e\[[0-9;]*m' '' -- "$out")
    string match -q '*86*' "$plain"
    and string match -q '*+22°*' "$plain"
    and string match -q '*🌕*' "$plain"
    and string match -q '*14:30*' "$plain"
    echo $status
) -eq 0

@test "install_show_preview weather uses km/h for metric and mph for uscs" (
    set -g tide_report_units m
    set -l m_out (_tide_report_install_show_preview weather medium normal 2>/dev/null | string collect)
    set -g tide_report_units u
    set -l u_out (_tide_report_install_show_preview weather medium normal 2>/dev/null | string collect)
    string match -q '*+22°*' "$m_out"
    and string match -q '*km/h*' "$m_out"
    and string match -q '*+72°*' "$u_out"
    and string match -q '*mph*' "$u_out"
    echo $status
) -eq 0

command rm -rf "$tmp"
