## Unit: Nerd Font detection, Unicode fallback defaults, and legacy migration.

source (dirname (dirname (status filename)))/../helpers/setup.fish

@test "has_nerd_font respects TIDE_REPORT_TEST_NERD_FONT hook" (
    set -lx TIDE_REPORT_TEST_NERD_FONT 1
    _tide_report_has_nerd_font
    set -l yes $status
    set -lx TIDE_REPORT_TEST_NERD_FONT 0
    _tide_report_has_nerd_font
    set -l no $status
    test $yes -eq 0; and test $no -ne 0
    echo $status
) -eq 0

@test "sync_default_symbols applies Nerd Font glyphs when available" (
    set -e tide_report_github_icon tide_report_github_icon_forks tide_report_github_icon_issues tide_report_github_icon_prs tide_report_tide_symbol_high tide_report_tide_symbol_low
    __tide_report_sync_default_symbols g true
    test "$tide_report_github_icon" = ""
    and test "$tide_report_github_icon_forks" = ""
    and test "$tide_report_github_icon_issues" = ""
    and test "$tide_report_github_icon_prs" = ""
    and test "$tide_report_tide_symbol_high" = "󰁞"
    and test "$tide_report_tide_symbol_low" = "󰁆"
    echo $status
) -eq 0

@test "sync_default_symbols applies Unicode fallbacks without Nerd Font" (
    __tide_report_sync_default_symbols g false
    test "$tide_report_github_icon" = "📦"
    and test "$tide_report_github_icon_forks" = "🔱"
    and test "$tide_report_github_icon_issues" = "🐛"
    and test "$tide_report_github_icon_prs" = "⇄"
    and test "$tide_report_tide_symbol_high" = "▲"
    and test "$tide_report_tide_symbol_low" = "▼"
    echo $status
) -eq 0

@test "sync_default_symbols migrates unmodified v1.x defaults and preserves custom user icons" (
    set -g tide_report_github_icon_stars "★"
    set -g tide_report_github_icon_forks "⑂"
    set -g tide_report_weather_unavailable_text "…"
    set -g tide_report_tide_symbol_high "⇞"
    set -g tide_report_tide_symbol_low "⇟"
    set -g tide_report_github_icon_watchers "👁custom"
    __tide_report_sync_default_symbols g true
    test "$tide_report_github_icon_stars" = "⭐"
    and test "$tide_report_github_icon_forks" = ""
    and test "$tide_report_weather_unavailable_text" = "🌦️…"
    and test "$tide_report_tide_symbol_high" = "󰁞"
    and test "$tide_report_tide_symbol_low" = "󰁆"
    and test "$tide_report_github_icon_watchers" = "👁custom"
    echo $status
) -eq 0
