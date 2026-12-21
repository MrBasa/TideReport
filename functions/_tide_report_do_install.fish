function _tide_report_do_install --description "Install TideReport defaults and prompt items (called by install event)" --argument-names context
    set -q context[1]; or set context install

    if not functions -q __tide_report_apply_defaults
        source (status dirname)/_tide_report_defaults.fish
    end
    if not functions -q _tide_report_install_show_preview
        source (status dirname)/_tide_report_prompt_helpers.fish
    end

    set -l default_color $tide_time_color
    set -l default_bg_color $tide_time_bg_color
    ## --- Check for Dev Branch Install ---
    ## Dev = TideReport entry has no @version (e.g. local path or MrBasa/TideReport without @v2).
    set -l _is_dev_install false
    if set -q _fisher_plugins
        for _p in $_fisher_plugins
            if string match -q '*tidereport*' (string lower -- "$_p")
                if not string match -q '*@*' "$_p"
                    set _is_dev_install true
                    break
                end
            end
        end
    end
    if test "$_is_dev_install" = true
        set -l cy (set_color --bold bryellow)
        set -l cc (set_color cyan --bold)
        set -l cn (set_color normal)
        echo "$cy""WARNING: This is a development branch! Please install from a release tag:""$cn"
        echo "  fisher install MrBasa/TideReport""$cc""@v2""$cn"
    end

    set -l cw_b (set_color --bold brwhite)
    set -l cn (set_color normal)
    echo "$cw_b""Installing TideReport v$_tide_report_version...""$cn"

    set -U tide_report_user_agent "tide-report/$_tide_report_version"
    set -l use_nf true
    set -l init_theme hybrid
    if not _tide_report_has_nerd_font
        set use_nf false
        set init_theme unicode
        set -l cy (set_color bryellow)
        echo "$cy""Note:""$cn"" Nerd Font not detected — Nerd Fonts are preferred for richer icons, but TideReport has configured Unicode fallbacks and will work without one."
    else if set -q tide_report_icon_theme; and contains -- "$tide_report_icon_theme" nerd unicode
        set init_theme "$tide_report_icon_theme"
    end
    __tide_report_apply_defaults U "$default_color" "$default_bg_color" "$init_theme"

    set -q tide_report_weather_units && set -U -e tide_report_weather_units
    set -q tide_report_tide_units && set -U -e tide_report_tide_units
    set -q tide_report_github_color_error && set -U -e tide_report_github_color_error
    set -q tide_report_weather_symbol_color && set -U -e tide_report_weather_symbol_color
    set -q tide_report_tide_symbol_color && set -U -e tide_report_tide_symbol_color

    if not set -q tide_left_prompt_items; or not set -q tide_right_prompt_items
        _tide_report_ensure_prompt_items 1
        type -q tide && tide reload 2>/dev/null; or true
        return 0
    end
    set -l left $tide_left_prompt_items
    set -l right $tide_right_prompt_items
    set -l our_items github weather moon tide
    set -l any_present false
    for item in $our_items
        if contains -- $item $left; or contains -- $item $right
            set any_present true
            break
        end
    end

    if not status is-interactive
        if $any_present
            echo (set_color brwhite)"TideReport prompt items already present; leaving your prompt configuration unchanged."(set_color normal)
            type -q tide && tide reload 2>/dev/null; or true
        else
            _tide_report_ensure_prompt_items 1
            type -q tide && tide reload 2>/dev/null; or true
            echo (set_color brwhite)"TideReport: added github (left), weather, moon (right). Run "(set_color cyan)"'tide reload'"(set_color brwhite)" if they don't appear."(set_color normal)
        end
    else
        set -l run_wizard false
        if test "$context" = update
            read -l -P (set_color brcyan)"Run the TideReport configuration wizard? "(set_color brgreen)"["(set_color bryellow)"y"(set_color brgreen)"/"(set_color bryellow)"N"(set_color brgreen)"]"(set_color brcyan)": "(set_color normal) wizard_reply
            set -l r (string trim (string lower -- "$wizard_reply"))
            if test -n "$r"; and test "$r" != "n"; and test "$r" != "no"
                if test "$r" = "y"; or test "$r" = "yes"
                    set run_wizard true
                end
            end
        else
            read -l -P (set_color brcyan)"Run the TideReport install wizard? "(set_color brgreen)"["(set_color bryellow)"Y"(set_color brgreen)"/"(set_color bryellow)"n"(set_color brgreen)"]"(set_color brcyan)": "(set_color normal) wizard_reply
            set -l r (string trim (string lower -- "$wizard_reply"))
            set run_wizard true
            if test "$r" = "n"; or test "$r" = "no"
                set run_wizard false
            end
        end
        if not $run_wizard
            if $any_present
                echo (set_color brwhite)"TideReport prompt items already present; leaving your prompt configuration unchanged."(set_color normal)
                type -q tide && tide reload 2>/dev/null; or true
            else
                _tide_report_ensure_prompt_items 1
                type -q tide && tide reload 2>/dev/null; or true
                echo (set_color brwhite)"TideReport: added github (left), weather, moon (right). Run "(set_color cyan)"'tide reload'"(set_color brwhite)" if they don't appear."(set_color normal)
            end
        else
            _tide_report_run_wizard "$default_color" "$default_bg_color" "$context"
        end
    end

    if not functions -q _tide_report_run_health_checks
        source (status dirname)/_tide_report_health_checks.fish
    end
    set -l skip_nf ""
    test "$use_nf" = false; and set skip_nf skip_nf_notice
    _tide_report_run_health_checks "" "" "$skip_nf"
end
