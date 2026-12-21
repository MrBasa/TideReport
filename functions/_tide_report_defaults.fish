## TideReport :: Shared defaults, Nerd Font detection, and symbol sync

function _tide_report_has_nerd_font --description "Return 0 when a Nerd Font appears active in the current terminal/Tide config"
    if set -q TIDE_REPORT_TEST_NERD_FONT
        test "$TIDE_REPORT_TEST_NERD_FONT" = 1
        return $status
    end

    set -l tide_glyphs ""
    set -q tide_git_icon; and set tide_glyphs "$tide_glyphs$tide_git_icon"
    set -q tide_pwd_icon; and set tide_glyphs "$tide_glyphs$tide_pwd_icon"
    set -q tide_left_prompt_separator_diff_color; and set tide_glyphs "$tide_glyphs$tide_left_prompt_separator_diff_color"
    set -q tide_right_prompt_prefix; and set tide_glyphs "$tide_glyphs$tide_right_prompt_prefix"
    if test -n "$tide_glyphs"; and string match -qr '[\x{E000}-\x{F8FF}\x{F0000}-\x{FFFFF}]' -- "$tide_glyphs"
        return 0
    end

    if set -q GHOSTTY_RESOURCES_DIR; or set -q KITTY_PID
        return 0
    end
    if set -q TERM_PROGRAM; and contains -- "$TERM_PROGRAM" WezTerm rio
        return 0
    end

    if command -q fc-list
        fc-list : family 2>/dev/null | string match -qir 'Nerd'
        and return 0
    end

    return 1
end

function __tide_report_set_if_missing --description "Set a variable only when it is missing" --argument-names scope var_name
    set -q $var_name; and return 0

    switch "$scope"
        case U
            set -U $var_name $argv[3..-1]
        case g
            set -g $var_name $argv[3..-1]
        case '*'
            return 1
    end
end

function __tide_report_set_symbol_default --description "Set a symbol/color var if unset or matching any known default/legacy value" --argument-names scope var_name target_val
    set -l should_set false
    if not set -q $var_name
        set should_set true
    else
        set -l current "$$var_name"
        for known in $argv[4..-1]
            if test "$current" = "$known"
                set should_set true
                break
            end
        end
    end

    if $should_set
        switch "$scope"
            case U
                set -U $var_name "$target_val"
            case g
                set -g $var_name "$target_val"
            case '*'
                return 1
        end
    end
end

function __tide_report_sync_default_symbols --description "Apply icon theme defaults (hybrid|nerd|unicode), migrating unmodified legacy values" --argument-names scope theme_or_nf
    set -q theme_or_nf[1]; or set theme_or_nf true
    set -l theme "hybrid"
    switch "$theme_or_nf"
        case hybrid nerd unicode
            set theme "$theme_or_nf"
        case false
            set theme "unicode"
        case '*'
            if set -q tide_report_icon_theme; and contains -- "$tide_report_icon_theme" hybrid nerd
                set theme "$tide_report_icon_theme"
            else
                set theme "hybrid"
            end
    end

    set -l nf_flag true
    test "$theme" = unicode; and set nf_flag false

    switch "$scope"
        case U
            set -U tide_report_icon_theme "$theme"
            set -U tide_report_use_nerd_font "$nf_flag"
        case g
            set -g tide_report_icon_theme "$theme"
            set -g tide_report_use_nerd_font "$nf_flag"
    end

    # Theme defaults (hybrid is default; md-bug \U000F00E4 for open issues in hybrid & nerd)
    set -l gh_icon ""
    set -l gh_stars "⭐"
    set -l gh_stars_color white
    set -l gh_forks ""
    set -l gh_watchers "👀"
    set -l gh_issues "󰃤"
    set -l gh_prs ""
    set -l gh_ci_pass "✅"
    set -l gh_ci_fail "❌"
    set -l gh_ci_pending "⏳"
    set -l gh_unavail "…"
    set -l weather_unavail "🌦️…"
    set -l moon_unavail "🌙…"
    set -l tide_icon "🌊"
    set -l tide_high "󰁞"
    set -l tide_low "󰁆"
    set -l tide_unavail "🌊…"

    switch "$theme"
        case nerd
            set gh_stars ""
            set gh_stars_color F1FA8C
            set gh_watchers ""
            set gh_ci_pass ""
            set gh_ci_fail ""
            set gh_ci_pending ""
            set weather_unavail "󰖐…"
            set moon_unavail "…"
            set tide_icon "󰞍"
            set tide_unavail "󰞍…"
        case unicode
            set gh_icon "📦"
            set gh_forks "🔱"
            set gh_issues "🐛"
            set gh_prs "⇄"
            set gh_unavail "📦…"
            set tide_high "▲"
            set tide_low "▼"
    end

    __tide_report_set_symbol_default "$scope" tide_report_github_icon "$gh_icon" "" "📦" "🐙"
    __tide_report_set_symbol_default "$scope" tide_report_github_icon_stars "$gh_stars" "⭐" "" "★"
    __tide_report_set_symbol_default "$scope" tide_report_github_icon_forks "$gh_forks" "⑂" "" "🔱" "🍴"
    __tide_report_set_symbol_default "$scope" tide_report_github_icon_watchers "$gh_watchers" "👀" "" ""
    __tide_report_set_symbol_default "$scope" tide_report_github_icon_issues "$gh_issues" "!" "" "󰃤" "" "🐛" "❗"
    __tide_report_set_symbol_default "$scope" tide_report_github_icon_prs "$gh_prs" "PR" "" "⇄" "🔀"
    __tide_report_set_symbol_default "$scope" tide_report_github_icon_ci_pass "$gh_ci_pass" "✅" "" "✔" "✓"
    __tide_report_set_symbol_default "$scope" tide_report_github_icon_ci_fail "$gh_ci_fail" "❌" "" "✗"
    __tide_report_set_symbol_default "$scope" tide_report_github_icon_ci_pending "$gh_ci_pending" "⏳" ""
    __tide_report_set_symbol_default "$scope" tide_report_github_unavailable_text "$gh_unavail" "…" "..." "📦…" "🐙…"

    __tide_report_set_symbol_default "$scope" tide_report_github_color_stars "$gh_stars_color" white F1FA8C yellow
    __tide_report_set_symbol_default "$scope" tide_report_github_color_forks 8BE9FD yellow
    __tide_report_set_symbol_default "$scope" tide_report_github_color_watchers white yellow
    __tide_report_set_symbol_default "$scope" tide_report_github_color_issues FFB86C yellow
    __tide_report_set_symbol_default "$scope" tide_report_github_color_prs BD93F9 yellow

    # Weather / Moon unavailable + high-contrast Option A arrows
    __tide_report_set_symbol_default "$scope" tide_report_weather_unavailable_text "$weather_unavail" "🌦️…" "󰖐…" "…" "..."
    __tide_report_set_symbol_default "$scope" tide_report_moon_unavailable_text "$moon_unavail" "🌙…" "…" "…" "..."
    __tide_report_set_if_missing "$scope" tide_report_weather_wind_color F1FA8C

    # Tide (Option A: high-contrast green High / warm orange Low vector arrows)
    __tide_report_set_symbol_default "$scope" tide_report_tide_icon "$tide_icon" "🌊" "󰞍"
    __tide_report_set_symbol_default "$scope" tide_report_tide_symbol_high "$tide_high" "⇞" "󰁞" "▲" "⬆" "⬆️"
    __tide_report_set_symbol_default "$scope" tide_report_tide_symbol_low "$tide_low" "⇟" "󰁆" "▼" "⬇" "⬇️"
    __tide_report_set_if_missing "$scope" tide_report_tide_color_high 50FA7B
    __tide_report_set_if_missing "$scope" tide_report_tide_color_low FFB86C
    __tide_report_set_symbol_default "$scope" tide_report_tide_unavailable_text "$tide_unavail" "🌊…" "🌊..." "󰞍…"
end

function __tide_report_apply_defaults --description "Apply TideReport defaults for the requested variable scope" --argument-names scope default_color default_bg_color use_nf
    set -q use_nf[1]; or set use_nf true

    set -l ver "unknown"
    set -q _tide_report_version; and test -n "$_tide_report_version"; and set ver "$_tide_report_version"
    __tide_report_set_if_missing "$scope" tide_report_user_agent "tide-report/$ver"
    __tide_report_set_if_missing "$scope" tide_report_log_expected 1
    __tide_report_set_if_missing "$scope" tide_report_service_timeout_millis 6000
    __tide_report_set_if_missing "$scope" tide_report_wttr_url "https://wttr.in"
    __tide_report_set_if_missing "$scope" tide_report_weather_provider "openmeteo"
    __tide_report_set_if_missing "$scope" tide_report_units "m"
    __tide_report_set_if_missing "$scope" tide_time_format "%H:%M"

    __tide_report_set_if_missing "$scope" tide_weather_color $default_color
    __tide_report_set_if_missing "$scope" tide_weather_bg_color $default_bg_color
    __tide_report_set_if_missing "$scope" tide_report_weather_format "%c %t %d%w"
    __tide_report_set_if_missing "$scope" tide_report_weather_location ""
    __tide_report_set_if_missing "$scope" tide_report_weather_refresh_seconds 300
    __tide_report_set_if_missing "$scope" tide_report_weather_expire_seconds 900
    __tide_report_set_if_missing "$scope" tide_report_weather_language "en"
    __tide_report_set_if_missing "$scope" tide_report_weather_unavailable_color red

    __tide_report_set_if_missing "$scope" tide_moon_color $default_color
    __tide_report_set_if_missing "$scope" tide_moon_bg_color $default_bg_color
    __tide_report_set_if_missing "$scope" tide_report_moon_provider "local"
    __tide_report_set_if_missing "$scope" tide_report_moon_refresh_seconds 14400
    __tide_report_set_if_missing "$scope" tide_report_moon_expire_seconds 28800
    __tide_report_set_if_missing "$scope" tide_report_moon_unavailable_color red

    __tide_report_set_if_missing "$scope" tide_tide_color 0087AF
    __tide_report_set_if_missing "$scope" tide_tide_bg_color $default_bg_color
    __tide_report_set_if_missing "$scope" tide_report_tide_station_id "8443970"
    __tide_report_set_if_missing "$scope" tide_report_tide_refresh_seconds 14400
    __tide_report_set_if_missing "$scope" tide_report_tide_expire_seconds 28800
    __tide_report_set_if_missing "$scope" tide_report_tide_unavailable_color red
    __tide_report_set_if_missing "$scope" tide_report_tide_show_level "true"

    __tide_report_set_if_missing "$scope" tide_github_color white
    __tide_report_set_if_missing "$scope" tide_github_bg_color $default_bg_color
    __tide_report_set_if_missing "$scope" tide_report_github_show_ci true
    __tide_report_set_if_missing "$scope" tide_report_github_color_ci_pass green
    __tide_report_set_if_missing "$scope" tide_report_github_color_ci_fail red
    __tide_report_set_if_missing "$scope" tide_report_github_color_ci_pending yellow
    __tide_report_set_if_missing "$scope" tide_report_github_refresh_seconds 30
    __tide_report_set_if_missing "$scope" tide_report_github_ci_refresh_seconds 60
    __tide_report_set_if_missing "$scope" tide_report_github_ci_expire_seconds 180
    __tide_report_set_if_missing "$scope" tide_report_github_ci_running_refresh_seconds 5
    __tide_report_set_if_missing "$scope" tide_report_github_unavailable_color red

    __tide_report_sync_default_symbols "$scope" "$use_nf"
end
