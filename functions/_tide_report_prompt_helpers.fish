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

function _tide_report_install_show_preview --description "Echo sample output for one item or all items with separators" --argument-names which_item weather_format default_bg_color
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
    set -q which_item || set which_item all
    set -q weather_format || set weather_format medium
    set -q default_bg_color || set default_bg_color (set -q tide_time_bg_color && echo $tide_time_bg_color || echo "normal")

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
    set -l sep_color "$tide_color_separator_same_color"
    set -l conn_color "$tide_prompt_color_frame_and_connection"

    set -l temp_sample "+22°"
    set -l feels_sample "+21°"
    set -l wind_sample "12km/h"
    if set -q tide_report_units; and test "$tide_report_units" = "u"
        set temp_sample "+72°"
        set feels_sample "+71°"
        set wind_sample "7mph"
    end

    set -l wind_arrow (__tide_report_get_wind_arrow N)
    if test "$which_item" = "all"
        set -l gh_out (__tide_report_render_github 86 75 30 9 42 pass | string collect)
        set -l w_fmt "%c %t %d%w"
        test "$weather_format" = "concise" && set w_fmt "%c %t"
        test "$weather_format" = "detailed" && set w_fmt "%c %t (%f) 💧%h %d%w"
        set -l weather_out (__tide_report_render_weather "$temp_sample" "$feels_sample" "☀️" "Clear" "$wind_sample" "$wind_arrow" "65%" "" "" "" "$w_fmt" | string collect)
        set -l moon_out (__tide_report_get_moon_emoji "Full Moon")
        set -l tide_out (__tide_report_render_tide H "14:30" 3.2 true | string collect)

        set -l c_time (set_color $tide_time_color -b $tide_github_bg_color)
        set -l c_gh (set_color $tide_github_color -b $tide_github_bg_color)
        set -l c_conn (set_color $conn_color -b 000000)
        set -l c_w (set_color $tide_weather_color -b $tide_weather_bg_color)
        set -l c_m (set_color $tide_moon_color -b $tide_moon_bg_color)
        set -l c_t (set_color $tide_tide_color -b $tide_tide_bg_color)
        set -l c_norm (set_color normal)
        set -l c_brw (set_color brwhite)

        set -l left_part ""
        if __tide_report_preview_show_leading_ellipsis
            set left_part "$c_time … "
            if test -n "$lsep"
                set left_part "$left_part"(__tide_report_powerline_sep "$lsep " $tide_github_bg_color $tide_github_bg_color)
            end
        end
        set left_part "$left_part$c_gh $gh_out "
        if test -n "$left_suffix"
            set left_part "$left_part"(__tide_report_powerline_sep "$left_suffix" $tide_github_bg_color 000000)
        end

        set -l mid "$c_conn$conn_icon$c_norm"

        set -l right_parts ""
        if test -n "$right_prefix"
            set right_parts "$right_parts"(__tide_report_powerline_sep "$right_prefix" $tide_weather_bg_color 000000)
        end
        if __tide_report_preview_show_leading_ellipsis
            set -l c_rtime (set_color $tide_time_color -b $tide_weather_bg_color)
            set right_parts "$right_parts$c_rtime … "
            if test -n "$rsep"
                set right_parts "$right_parts"(__tide_report_powerline_sep "$rsep " $tide_weather_bg_color $tide_weather_bg_color)
            end
        end
        set right_parts "$right_parts$c_w $weather_out"
        if test -n "$rsep"
            set right_parts "$right_parts"(__tide_report_powerline_sep " $rsep " $tide_moon_bg_color $tide_weather_bg_color)
        end
        set right_parts "$right_parts$c_m$moon_out"
        if test -n "$rsep"
            set right_parts "$right_parts"(__tide_report_powerline_sep " $rsep " $tide_tide_bg_color $tide_moon_bg_color)
        end
        set right_parts "$right_parts$c_t$tide_out $c_norm"

        echo "$c_brw$left_part$mid$right_parts$c_norm"
        return
    end

    set -l c_norm (set_color normal)
    set -l c_brw (set_color brwhite)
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
                set line "$line"(__tide_report_powerline_sep "$left_suffix" $tide_github_bg_color 000000)
            end
            echo "$c_brw$line$c_norm"
        case weather
            set -l w_fmt "%c %t %d%w"
            test "$weather_format" = "concise" && set w_fmt "%c %t"
            test "$weather_format" = "detailed" && set w_fmt "%c %t (%f) 💧%h %d%w"
            set -l out (__tide_report_render_weather "$temp_sample" "$feels_sample" "☀️" "Clear" "$wind_sample" "$wind_arrow" "65%" "" "" "" "$w_fmt" | string collect)
            set -l line ""
            if test -n "$right_prefix"
                set line (__tide_report_powerline_sep "$right_prefix" $tide_weather_bg_color 000000)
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
            echo "$c_brw$line$c_norm"
        case moon
            set -l out (__tide_report_get_moon_emoji "Full Moon")
            set -l line ""
            if test -n "$right_prefix"
                set line (__tide_report_powerline_sep "$right_prefix" $tide_moon_bg_color 000000)
            end
            if __tide_report_preview_show_leading_ellipsis
                set -l c_time (set_color $tide_time_color -b $tide_moon_bg_color)
                set line "$line$c_time … "
                if test -n "$rsep"
                    set line "$line"(__tide_report_powerline_sep "$rsep " $tide_moon_bg_color $tide_moon_bg_color)
                end
            end
            set -l c_m (set_color $tide_moon_color -b $tide_moon_bg_color)
            set line "$line$c_m $out $c_norm"
            echo "$c_brw$line$c_norm"
        case tide
            set -l out (__tide_report_render_tide H "14:30" 3.2 true | string collect)
            set -l line ""
            if test -n "$right_prefix"
                set line (__tide_report_powerline_sep "$right_prefix" $tide_tide_bg_color 000000)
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
            echo "$c_brw$line$c_norm"
    end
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
