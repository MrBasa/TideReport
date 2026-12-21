## Maintainer-only Tide prompt styling for docs/assets/prompt-previews/.
##
## Applied by scripts/generate_prompt_previews.fish before calling
## _tide_report_install_show_preview. Not used on the live prompt path or Fisher installs.

set -g _preview_terminal_bg 000000
set -g _preview_segment_bg 444444

set -g _preview_time_color 5FAFAF
set -g _preview_github_color white
set -g _preview_weather_color 5FAFAF
set -g _preview_moon_color 5FAFAF
set -g _preview_tide_color 5FAFAF

set -g _preview_powerline_prefix \uE0B2
set -g _preview_powerline_separator \uE0B3
set -g _preview_powerline_left_separator \uE0B0
set -g _preview_left_suffix \uE0B0
set -g _preview_separator_color brblack

set -g _preview_connection_icon ·
set -g _preview_connection_repeats 18
set -g _preview_connection_color brblack

set -g _preview_font_family "FiraCode Nerd Font Mono, Noto Color Emoji"
set -g _preview_font_size 15

function __prompt_preview_apply_tide_appearance --description "Map _preview_* settings to tide_* for install_show_preview"
    set -g tide_time_color $_preview_time_color
    set -g tide_time_bg_color $_preview_segment_bg
    set -g tide_github_bg_color $_preview_segment_bg
    set -g tide_weather_bg_color $_preview_segment_bg
    set -g tide_moon_bg_color $_preview_segment_bg
    set -g tide_tide_bg_color $_preview_segment_bg

    set -g tide_github_color $_preview_github_color
    set -g tide_weather_color $_preview_weather_color
    set -g tide_moon_color $_preview_moon_color
    set -g tide_tide_color $_preview_tide_color

    set -g tide_left_prompt_separator_same_color $_preview_powerline_left_separator
    set -g tide_left_prompt_separator_diff_color $_preview_powerline_left_separator
    set -g tide_left_prompt_suffix $_preview_left_suffix

    set -g tide_right_prompt_prefix $_preview_powerline_prefix
    set -g tide_right_prompt_separator_same_color $_preview_powerline_separator
    set -g tide_right_prompt_separator_diff_color $_preview_powerline_separator

    set -g tide_color_separator_same_color $_preview_separator_color
    set -g tide_prompt_icon_connection (string repeat -n $_preview_connection_repeats -- "$_preview_connection_icon")
    set -g tide_prompt_color_frame_and_connection $_preview_connection_color
    set -g _tide_report_preview_omit_leading_ellipsis 1
end
