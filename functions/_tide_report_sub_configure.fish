function _tide_report_sub_configure --description "Run the TideReport configuration wizard"
    if not status is-interactive
        echo "tide-report configure: requires an interactive terminal." >&2
        return 1
    end

    if not functions -q _tide_report_has_nerd_font
        source (status dirname)/_tide_report_defaults.fish
    end
    if not functions -q _tide_report_install_show_preview
        source (status dirname)/_tide_report_prompt_helpers.fish
    end

    set -l use_nf true
    set -l init_theme hybrid
    if not _tide_report_has_nerd_font
        set use_nf false
        set init_theme unicode
        set -l cy (set_color bryellow)
        set -l cn (set_color normal)
        echo "$cy""Note:""$cn"" Nerd Font not detected — Nerd Fonts are preferred for richer icons, but TideReport has configured Unicode fallbacks and will work without one."
    else if set -q tide_report_icon_theme; and contains -- "$tide_report_icon_theme" nerd unicode
        set init_theme "$tide_report_icon_theme"
    end
    __tide_report_sync_default_symbols U "$init_theme"

    set -l default_color $tide_time_color
    set -l default_bg_color $tide_time_bg_color
    _tide_report_run_wizard "$default_color" "$default_bg_color" configure

    if not functions -q _tide_report_run_health_checks
        source (status dirname)/_tide_report_health_checks.fish
    end
    set -l skip_nf ""
    test "$use_nf" = false; and set skip_nf skip_nf_notice
    _tide_report_run_health_checks "" "" "$skip_nf"
end
