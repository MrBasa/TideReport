## TideReport :: Prompt mutation and preview helpers

function _tide_report_warn_global_prompt_items --description "Warn when a global shadows; show session fix and config.fish line" --argument-names left_list right_list
    set -q left_list || set left_list ""
    set -q right_list || set right_list ""
    set -q -g tide_left_prompt_items; or set -q -g tide_right_prompt_items; or return 0
    set -l c_warn (set_color bryellow)
    set -l c_white (set_color brwhite)
    set -l c_cyan (set_color cyan)
    set -l c_norm (set_color normal)
    echo "$c_warn""You have tide_left_prompt_items and/or tide_right_prompt_items set globally (e.g. in config.fish), which overrides the list we just updated.""$c_norm"
    echo "$c_white""To see the change in this session, run:""$c_norm"
    echo "$c_cyan""  set -e -g tide_left_prompt_items ; set -e -g tide_right_prompt_items ; tide reload""$c_norm"
    echo "$c_white""To make it permanent, update the corresponding line(s) in your config.fish. Example:""$c_norm"
    test -n "$left_list"; and echo "$c_cyan""  set -g tide_left_prompt_items $left_list""$c_norm"
    test -n "$right_list"; and echo "$c_cyan""  set -g tide_right_prompt_items $right_list""$c_norm"
end

function __tide_report_preview_show_leading_ellipsis --description "True when preview/wizard should show the leading … placeholder segment"
    set -q _tide_report_preview_omit_leading_ellipsis; and test "$_tide_report_preview_omit_leading_ellipsis" = 1; and return 1
    return 0
end

function __tide_report_powerline_sep --description "set_color for a Powerline separator (next bg as fg; visible when bgs match)" --argument-names sep_glyph next_bg current_bg
    set -l fg $next_bg
    if test "$fg" = "$current_bg"
        if set -q tide_color_separator_same_color; and test -n "$tide_color_separator_same_color"
            set fg $tide_color_separator_same_color
        end
    end
    set -l c (set_color $fg -b $current_bg)
    echo "$c$sep_glyph"
end

function _tide_report_install_show_preview --description "Echo sample output for one item or all items with separators" --argument-names which_item weather_format default_bg_color items_csv theme_override
    set -l _dir (status dirname)
    if not functions -q __tide_report_render_github
        source "$_dir/_tide_report_github_parse.fish"
    end
    if not functions -q __tide_report_render_weather
        source "$_dir/_tide_item_weather.fish"
    end
    if not functions -q __tide_report_get_moon_emoji
        source "$_dir/_tide_item_moon.fish"
    end
    if not functions -q __tide_report_render_tide
        source "$_dir/_tide_report_tide_helpers.fish"
    end
    set -q which_item[1]; and test -n "$which_item"; or set which_item all
    set -q weather_format[1]; and test -n "$weather_format"; or set weather_format medium
    set -q default_bg_color[1]; and test -n "$default_bg_color"; or set default_bg_color (set -q tide_time_bg_color && echo $tide_time_bg_color || echo "normal")

    # Optional theme override: save/restore -g vars (Fish set -l is lexically scoped, not dynamic,
    # so child render helpers read -g/-U). Never touches -U universal variables.
    set -l active_theme hybrid
    set -l _theme_vars \
        tide_report_icon_theme tide_report_use_nerd_font \
        tide_report_github_icon tide_report_github_icon_stars tide_report_github_color_stars \
        tide_report_github_icon_forks tide_report_github_icon_watchers tide_report_github_icon_issues \
        tide_report_github_icon_prs tide_report_github_icon_ci_pass tide_report_github_icon_ci_fail \
        tide_report_github_icon_ci_pending tide_report_tide_icon tide_report_tide_symbol_high \
        tide_report_tide_symbol_low
    set -l _saved_theme_state
    set -l _did_override_theme false
    if set -q theme_override[1]; and contains -- "$theme_override" hybrid nerd unicode
        set _did_override_theme true
        set active_theme "$theme_override"
        for tv in $_theme_vars
            if set -q -g $tv
                set -a _saved_theme_state "1|$$tv"
            else
                set -a _saved_theme_state "0|"
            end
        end
        set -g tide_report_icon_theme "$active_theme"
        set -g tide_report_use_nerd_font true
        test "$active_theme" = unicode; and set -g tide_report_use_nerd_font false
        set -g tide_report_github_icon ""
        set -g tide_report_github_icon_stars "⭐"
        set -g tide_report_github_color_stars white
        set -g tide_report_github_icon_forks ""
        set -g tide_report_github_icon_watchers "👀"
        set -g tide_report_github_icon_issues "󰃤"
        set -g tide_report_github_icon_prs ""
        set -g tide_report_github_icon_ci_pass "✅"
        set -g tide_report_github_icon_ci_fail "❌"
        set -g tide_report_github_icon_ci_pending "⏳"
        set -g tide_report_tide_icon "🌊"
        set -g tide_report_tide_symbol_high "󰁞"
        set -g tide_report_tide_symbol_low "󰁆"
        switch "$active_theme"
            case nerd
                set -g tide_report_github_icon_stars ""
                set -g tide_report_github_color_stars F1FA8C
                set -g tide_report_github_icon_watchers ""
                set -g tide_report_github_icon_ci_pass ""
                set -g tide_report_github_icon_ci_fail ""
                set -g tide_report_github_icon_ci_pending ""
                set -g tide_report_tide_icon "󰞍"
            case unicode
                set -g tide_report_github_icon "📦"
                set -g tide_report_github_icon_forks "🔱"
                set -g tide_report_github_icon_issues "🐛"
                set -g tide_report_github_icon_prs "⇄"
                set -g tide_report_tide_symbol_high "▲"
                set -g tide_report_tide_symbol_low "▼"
        end
    else if set -q tide_report_icon_theme; and test -n "$tide_report_icon_theme"
        set active_theme "$tide_report_icon_theme"
    end

    set -q tide_github_bg_color || set -l tide_github_bg_color $default_bg_color
    set -q tide_weather_bg_color || set -l tide_weather_bg_color $default_bg_color
    set -q tide_moon_bg_color || set -l tide_moon_bg_color $default_bg_color
    set -q tide_tide_bg_color || set -l tide_tide_bg_color $default_bg_color
    set -q tide_time_color || set -l tide_time_color grey
    set -q tide_github_color || set -l tide_github_color $tide_time_color
    set -q tide_weather_color || set -l tide_weather_color $tide_time_color
    set -q tide_moon_color || set -l tide_moon_color $tide_time_color
    set -q tide_tide_color || set -l tide_tide_color $tide_time_color

    set -q tide_left_prompt_separator_same_color || set -l tide_left_prompt_separator_same_color ""
    set -q tide_left_prompt_separator_diff_color || set -l tide_left_prompt_separator_diff_color ""
    set -q tide_left_prompt_suffix || set -l tide_left_prompt_suffix ""
    set -q tide_right_prompt_prefix || set -l tide_right_prompt_prefix ""
    set -q tide_right_prompt_separator_same_color || set -l tide_right_prompt_separator_same_color ""
    set -q tide_right_prompt_separator_diff_color || set -l tide_right_prompt_separator_diff_color ""
    set -q tide_prompt_icon_connection || set -l tide_prompt_icon_connection ""
    set -q tide_prompt_color_frame_and_connection || set -l tide_prompt_color_frame_and_connection "normal"
    set -q tide_color_separator_same_color || set -l tide_color_separator_same_color ""

    set -l lsep "$tide_left_prompt_separator_same_color"
    test -z "$lsep" && set lsep "$tide_left_prompt_separator_diff_color"
    set -l left_suffix "$tide_left_prompt_suffix"
    set -l right_prefix "$tide_right_prompt_prefix"
    set -l rsep "$tide_right_prompt_separator_same_color"
    test -z "$rsep" && set rsep "$tide_right_prompt_separator_diff_color"
    test -z "$rsep" && set rsep " "
    set -l conn_icon "$tide_prompt_icon_connection"
    test -z "$conn_icon" && set conn_icon "─"
    set -l conn_color "$tide_prompt_color_frame_and_connection"

    set -l temp_sample "+22°"
    set -l feels_sample "+21°"
    set -l wind_sample "12km/h"
    if set -q tide_report_units; and test "$tide_report_units" = "u"
        set temp_sample "+72°"
        set feels_sample "+71°"
        set wind_sample "7mph"
    end

    set -l humidity_icon "💧"
    test "$active_theme" = nerd; and set humidity_icon "󰖌"
    set -l w_fmt "%c %t %d%w"
    switch "$weather_format"
        case concise
            set w_fmt "%c %t"
        case detailed
            set w_fmt "%c %t (%f) $humidity_icon%h %d%w"
        case medium
            set w_fmt "%c %t %d%w"
        case '*'
            string match -q '*%*' -- "$weather_format"; and set w_fmt "$weather_format"
    end

    set -l cond_glyph (__tide_report_get_weather_emoji 113 "$active_theme")
    set -l wind_arrow (__tide_report_get_wind_arrow N "$active_theme")
    set -l moon_out (__tide_report_get_moon_emoji "Full Moon" "$active_theme")

    set -l c_norm (set_color normal)
    set -l c_brw (set_color brwhite)

    set -l canvas_bg 000000
    set -q _tide_report_preview_canvas_bg; and test -n "$_tide_report_preview_canvas_bg"; and set canvas_bg "$_tide_report_preview_canvas_bg"
    set -l rendered_line ""

    if test "$which_item" = "all"
        set -l show_items github weather moon tide
        if set -q items_csv[1]; and test -n "$items_csv"
            set show_items (string split "," -- "$items_csv")
        end

        set -l left_part ""
        if contains -- github $show_items
            set -l gh_out (__tide_report_render_github 86 75 30 9 42 pass | string collect)
            set -l c_time (set_color $tide_time_color -b $tide_github_bg_color)
            set -l c_gh (set_color $tide_github_color -b $tide_github_bg_color)
            if __tide_report_preview_show_leading_ellipsis
                set left_part "$c_time … "
                if test -n "$lsep"
                    set left_part "$left_part"(__tide_report_powerline_sep "$lsep " $tide_github_bg_color $tide_github_bg_color)
                end
            end
            set left_part "$left_part$c_gh $gh_out "
            if test -n "$left_suffix"
                set left_part "$left_part"(__tide_report_powerline_sep "$left_suffix" $tide_github_bg_color $canvas_bg)
            end
        end

        set -l right_items
        for ri in weather moon tide
            contains -- $ri $show_items; and set -a right_items $ri
        end

        set -l right_parts ""
        if test (count $right_items) -gt 0
            set -l first_bg $tide_weather_bg_color
            test "$right_items[1]" = moon; and set first_bg $tide_moon_bg_color
            test "$right_items[1]" = tide; and set first_bg $tide_tide_bg_color
            if test -n "$right_prefix"
                set right_parts "$right_parts"(__tide_report_powerline_sep "$right_prefix" $first_bg $canvas_bg)
            end
            if __tide_report_preview_show_leading_ellipsis
                set -l c_rtime (set_color $tide_time_color -b $first_bg)
                set right_parts "$right_parts$c_rtime … "
                if test -n "$rsep"
                    set right_parts "$right_parts"(__tide_report_powerline_sep "$rsep " $first_bg $first_bg)
                end
            end

            set -l prev_bg ""
            for ri in $right_items
                set -l cur_bg $tide_weather_bg_color
                set -l cur_fg $tide_weather_color
                set -l cur_out ""
                switch "$ri"
                    case weather
                        set cur_bg $tide_weather_bg_color
                        set cur_fg $tide_weather_color
                        set cur_out (__tide_report_render_weather "$temp_sample" "$feels_sample" "$cond_glyph" "Clear" "$wind_sample" "$wind_arrow" "65%" "" "" "" "$w_fmt" | string collect)
                    case moon
                        set cur_bg $tide_moon_bg_color
                        set cur_fg $tide_moon_color
                        set cur_out "$moon_out"
                    case tide
                        set cur_bg $tide_tide_bg_color
                        set cur_fg $tide_tide_color
                        set cur_out (__tide_report_render_tide H "14:30" 3.2 true | string collect)
                end
                set -l c_seg (set_color $cur_fg -b $cur_bg)
                if test -n "$prev_bg"; and test -n "$rsep"
                    set right_parts "$right_parts"(__tide_report_powerline_sep " $rsep " $cur_bg $prev_bg)"$c_seg$cur_out"
                else
                    set right_parts "$right_parts$c_seg $cur_out"
                end
                set prev_bg "$cur_bg"
            end
            set right_parts "$right_parts $c_norm"
        end

        set -l mid ""
        if test -n "$left_part"; and test -n "$right_parts"
            set -l c_conn (set_color $conn_color -b $canvas_bg)
            set mid "$c_conn$conn_icon$c_norm"
        end
        set rendered_line "$c_brw$left_part$mid$right_parts$c_norm"
    else
        switch "$which_item"
            case github
                set -l out (__tide_report_render_github 86 75 30 9 42 pass | string collect)
                set -l line ""
                if __tide_report_preview_show_leading_ellipsis
                    set -l c_time (set_color $tide_time_color -b $tide_github_bg_color)
                    set line "$c_time … "
                    if test -n "$lsep"
                        set line "$line"(__tide_report_powerline_sep "$lsep " $tide_github_bg_color $tide_github_bg_color)
                    end
                end
                set -l c_gh (set_color $tide_github_color -b $tide_github_bg_color)
                set line "$line$c_gh $out "
                if test -n "$left_suffix"
                    set line "$line"(__tide_report_powerline_sep "$left_suffix" $tide_github_bg_color $canvas_bg)
                end
                set rendered_line "$c_brw$line$c_norm"
            case weather
                set -l out (__tide_report_render_weather "$temp_sample" "$feels_sample" "$cond_glyph" "Clear" "$wind_sample" "$wind_arrow" "65%" "" "" "" "$w_fmt" | string collect)
                set -l line ""
                if test -n "$right_prefix"
                    set line (__tide_report_powerline_sep "$right_prefix" $tide_weather_bg_color $canvas_bg)
                end
                if __tide_report_preview_show_leading_ellipsis
                    set -l c_time (set_color $tide_time_color -b $tide_weather_bg_color)
                    set line "$line$c_time … "
                    if test -n "$rsep"
                        set line "$line"(__tide_report_powerline_sep "$rsep " $tide_weather_bg_color $tide_weather_bg_color)
                    end
                end
                set -l c_w (set_color $tide_weather_color -b $tide_weather_bg_color)
                set line "$line$c_w $out $c_norm"
                set rendered_line "$c_brw$line$c_norm"
            case moon
                set -l line ""
                if test -n "$right_prefix"
                    set line (__tide_report_powerline_sep "$right_prefix" $tide_moon_bg_color $canvas_bg)
                end
                if __tide_report_preview_show_leading_ellipsis
                    set -l c_time (set_color $tide_time_color -b $tide_moon_bg_color)
                    set line "$line$c_time … "
                    if test -n "$rsep"
                        set line "$line"(__tide_report_powerline_sep "$rsep " $tide_moon_bg_color $tide_moon_bg_color)
                    end
                end
                set -l c_m (set_color $tide_moon_color -b $tide_moon_bg_color)
                set line "$line$c_m $moon_out $c_norm"
                set rendered_line "$c_brw$line$c_norm"
            case tide
                set -l out (__tide_report_render_tide H "14:30" 3.2 true | string collect)
                set -l line ""
                if test -n "$right_prefix"
                    set line (__tide_report_powerline_sep "$right_prefix" $tide_tide_bg_color $canvas_bg)
                end
                if __tide_report_preview_show_leading_ellipsis
                    set -l c_time (set_color $tide_time_color -b $tide_tide_bg_color)
                    set line "$line$c_time … "
                    if test -n "$rsep"
                        set line "$line"(__tide_report_powerline_sep "$rsep " $tide_tide_bg_color $tide_tide_bg_color)
                    end
                end
                set -l c_t (set_color $tide_tide_color -b $tide_tide_bg_color)
                set line "$line$c_t $out $c_norm"
                set rendered_line "$c_brw$line$c_norm"
        end
    end

    if $_did_override_theme
        for idx in (seq 1 (count $_theme_vars))
            set -l tv $_theme_vars[$idx]
            set -l entry (string split -m 1 '|' -- "$_saved_theme_state[$idx]")
            if test "$entry[1]" = 1
                set -g $tv "$entry[2]"
            else
                set -e -g $tv 2>/dev/null
            end
        end
    end

    echo "$rendered_line"
end

function _tide_report_sync_prompt_items --description "Sync TideReport items to exact selected left/right sets (removing deselected ones)" --argument-names left_add right_add
    set -q tide_left_prompt_items || return 0
    set -q tide_right_prompt_items || return 0
    set -l our_items github weather moon tide
    set -l left
    for item in $tide_left_prompt_items
        contains -- $item $our_items; or set -a left $item
    end
    set -l right
    for item in $tide_right_prompt_items
        contains -- $item $our_items; or set -a right $item
    end
    set -l left_items (string split " " -- (string trim -- "$left_add"))
    set -l right_items (string split " " -- (string trim -- "$right_add"))
    set -l new_left $left
    for item in $left_items
        test -z "$item"; and continue
        if not contains -- $item $new_left
            if test "$item" = github
                if contains -- git $new_left
                    set -l out
                    for i in $new_left
                        set -a out $i
                        test "$i" = git; and set -a out github
                    end
                    set new_left $out
                else if contains -- pwd $new_left
                    set -l out
                    for i in $new_left
                        test "$i" = pwd; and set -a out github
                        set -a out $i
                    end
                    set new_left $out
                else
                    set -a new_left github
                end
            else
                set -a new_left $item
            end
        end
    end
    set -l new_right $right
    for item in $right_items
        test -z "$item"; and continue
        contains -- $item $new_right; or set -a new_right $item
    end
    set -U tide_left_prompt_items $new_left
    set -U tide_right_prompt_items $new_right
    _tide_report_warn_global_prompt_items (string join " " $new_left) (string join " " $new_right)
end

function _tide_report_apply_prompt_items --description "Add selected TideReport items to left/right prompt lists" --argument-names left_add right_add
    set -q tide_left_prompt_items || return 0
    set -q tide_right_prompt_items || return 0
    set -l left $tide_left_prompt_items
    set -l right $tide_right_prompt_items
    set -l left_items (string split " " -- (string trim -- "$left_add"))
    set -l right_items (string split " " -- (string trim -- "$right_add"))

    set -l new_left $left
    for item in $left_items
        test -z "$item" && continue
        if not contains -- $item $new_left
            if test "$item" = "github"
                if contains -- git $left
                    set -l out
                    for i in $new_left
                        set -a out $i
                        if test "$i" = "git"
                            set -a out github
                        end
                    end
                    set new_left $out
                else if contains -- pwd $left
                    set -l out
                    for i in $new_left
                        if test "$i" = "pwd"
                            set -a out github
                        end
                        set -a out $i
                    end
                    set new_left $out
                else
                    set new_left $new_left github
                end
            end
        end
    end

    set -l new_right $right
    for item in $right_items
        test -z "$item" && continue
        if not contains -- $item $new_right
            set new_right $new_right $item
        end
    end

    set -U tide_left_prompt_items $new_left
    set -U tide_right_prompt_items $new_right
    _tide_report_warn_global_prompt_items (string join " " $new_left) (string join " " $new_right)
end

function _tide_report_ensure_prompt_items --description "Ensure TideReport items exist in Tide prompt lists" --argument-names silent
    set -q tide_left_prompt_items || return 0
    set -q tide_right_prompt_items || return 0
    set -l left $tide_left_prompt_items
    set -l right $tide_right_prompt_items
    set -l our_items github weather moon tide
    for item in $our_items
        if contains -- $item $left; or contains -- $item $right
            return 0
        end
    end
    _tide_report_apply_prompt_items github "weather moon"
    if test "$silent" != "1"
        echo (set_color brwhite)"TideReport: added prompt items. Run "(set_color cyan)"'tide reload'"(set_color brwhite)" if they don't appear."(set_color normal)
    end
end
