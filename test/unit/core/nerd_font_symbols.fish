## Unit: Nerd Font detection, 3 icon themes (hybrid/nerd/unicode), and legacy migration.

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

@test "has_nerd_font detects PUA glyphs in Tide icons without PCRE2 errors" (
    set -e TIDE_REPORT_TEST_NERD_FONT
    set -l saved_git $tide_git_icon
    set -g tide_git_icon ""
    set -l err_file (mktemp)
    _tide_report_has_nerd_font 2>"$err_file"
    set -l st $status
    set -l err_txt (command cat "$err_file" | string collect)
    command rm -f "$err_file"
    set -q saved_git[1]; and set -g tide_git_icon $saved_git; or set -e tide_git_icon
    test $st -eq 0; and test -z "$err_txt"
    echo $status
) -eq 0

@test "sync_default_symbols applies hybrid theme (default) with md-bug" (
    set -e tide_report_icon_theme tide_report_github_icon tide_report_github_icon_stars tide_report_github_icon_forks tide_report_github_icon_watchers tide_report_github_icon_issues tide_report_github_icon_prs tide_report_github_icon_ci_pass tide_report_tide_icon tide_report_tide_symbol_high tide_report_tide_symbol_low
    __tide_report_sync_default_symbols g hybrid
    test "$tide_report_icon_theme" = hybrid
    and test "$tide_report_use_nerd_font" = true
    and test "$tide_report_github_icon" = ""
    and test "$tide_report_github_icon_stars" = "⭐"
    and test "$tide_report_github_icon_forks" = ""
    and test "$tide_report_github_icon_issues" = "󰃤"
    and test "$tide_report_github_icon_prs" = ""
    and test "$tide_report_github_icon_ci_pass" = "✅"
    and test "$tide_report_tide_icon" = "🌊"
    and test "$tide_report_tide_symbol_high" = "󰁞"
    and test "$tide_report_tide_symbol_low" = "󰁆"
    echo $status
) -eq 0

@test "sync_default_symbols applies nerd vector theme across all modules" (
    __tide_report_sync_default_symbols g nerd
    test "$tide_report_icon_theme" = nerd
    and test "$tide_report_use_nerd_font" = true
    and test "$tide_report_github_icon" = ""
    and test "$tide_report_github_icon_stars" = ""
    and test "$tide_report_github_color_stars" = F1FA8C
    and test "$tide_report_github_icon_watchers" = ""
    and test "$tide_report_github_icon_issues" = "󰃤"
    and test "$tide_report_github_icon_ci_pass" = ""
    and test "$tide_report_github_icon_ci_fail" = ""
    and test "$tide_report_github_icon_ci_pending" = ""
    and test "$tide_report_tide_icon" = "󰞍"
    and test (__tide_report_get_weather_emoji 113) = "󰖙"
    and test (__tide_report_get_moon_emoji "Full Moon") = ""
    echo $status
) -eq 0

@test "sync_default_symbols applies unicode fallback theme without Nerd Font" (
    __tide_report_sync_default_symbols g unicode
    test "$tide_report_icon_theme" = unicode
    and test "$tide_report_use_nerd_font" = false
    and test "$tide_report_github_icon" = "📦"
    and test "$tide_report_github_icon_forks" = "🔱"
    and test "$tide_report_github_icon_issues" = "🐛"
    and test "$tide_report_github_icon_prs" = "⇄"
    and test "$tide_report_tide_icon" = "🌊"
    and test "$tide_report_tide_symbol_high" = "▲"
    and test "$tide_report_tide_symbol_low" = "▼"
    and test (__tide_report_get_weather_emoji 113) = "☀️"
    and test (__tide_report_get_moon_emoji "Full Moon") = "🌕"
    and test (__tide_report_get_wind_arrow N) = "↓"
    echo $status
) -eq 0

@test "sync_default_symbols migrates unmodified v1.x defaults and preserves custom user icons" (
    set -g tide_report_github_icon_stars "★"
    set -g tide_report_github_icon_forks "⑂"
    set -g tide_report_github_icon_issues ""
    set -g tide_report_weather_unavailable_text "…"
    set -g tide_report_tide_symbol_high "⇞"
    set -g tide_report_tide_symbol_low "⇟"
    set -g tide_report_github_icon_watchers "👁custom"
    __tide_report_sync_default_symbols g hybrid
    test "$tide_report_github_icon_stars" = "⭐"
    and test "$tide_report_github_icon_forks" = ""
    and test "$tide_report_github_icon_issues" = "󰃤"
    and test "$tide_report_weather_unavailable_text" = "🌦️…"
    and test "$tide_report_tide_symbol_high" = "󰁞"
    and test "$tide_report_tide_symbol_low" = "󰁆"
    and test "$tide_report_github_icon_watchers" = "👁custom"
    echo $status
) -eq 0
