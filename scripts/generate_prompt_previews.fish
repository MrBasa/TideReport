#!/usr/bin/env fish
## Maintainer-only: regenerate README showcase PNGs via PangoCairo.
##
## Fisher installs conf.d/, functions/, and completions/ only — not this script.
## Tune colors/fonts in scripts/prompt_preview_appearance.fish.
##
## Usage (from repo root):
##   fish scripts/generate_prompt_previews.fish [--open]
##
## Output: docs/assets/prompt-previews/{hero-prompt,github-states,weather-formats,moon-and-tide,icon-themes}.png

set -l repo_root (command realpath (status dirname)/..)
set -l out_dir "$repo_root/docs/assets/prompt-previews"
set -l appearance "$repo_root/scripts/prompt_preview_appearance.fish"
set -l converter "$repo_root/scripts/ansi_preview_to_png.py"
set -l open_when_done 0

argparse o/open -- $argv
or exit $status
set -q _flag_open; and set open_when_done 1

if not command -sq python3
    echo "generate_prompt_previews.fish: python3 is required" >&2
    exit 1
end

source "$appearance"
mkdir -p "$out_dir"

set -l tmp (command mktemp -d)
set -lx HOME "$tmp/home"
set -lx XDG_CONFIG_HOME "$tmp/.config"
set -lx XDG_DATA_HOME "$tmp/.local/share"
set -lx XDG_STATE_HOME "$tmp/.local/state"
set -lx TERM xterm-256color
mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME"

set -l card_bg "#12151B"

set -l card_script "$tmp/build_cards.fish"
printf '%s\n' \
    "set -g REPO_ROOT '$repo_root'" \
    'set -l out_tmp $argv[1]' \
    'source "$REPO_ROOT/test/helpers/setup.fish"' \
    'source "$REPO_ROOT/functions/_tide_report_prompt_helpers.fish"' \
    'source "$REPO_ROOT/functions/_tide_report_github_parse.fish"' \
    'source "$REPO_ROOT/functions/_tide_item_weather.fish"' \
    'source "$REPO_ROOT/functions/_tide_item_moon.fish"' \
    'source "$REPO_ROOT/functions/_tide_report_tide_helpers.fish"' \
    'source "$REPO_ROOT/scripts/prompt_preview_appearance.fish"' \
    '__prompt_preview_apply_tide_appearance' \
    '__tide_report_sync_default_symbols g hybrid' \
    'set -l c_bg "12151B"' \
    'set -l c_seg "30363D"' \
    'set -l c_norm (set_color normal)' \
    'set -l c_lbl (set_color 8B949E)' \
    'set -l c_dim (set_color 484F58)' \
    'set -l c_gh (set_color white -b $c_seg)' \
    'set -l c_w (set_color 79C0FF -b $c_seg)' \
    'set -l c_m (set_color E6EDF3 -b $c_seg)' \
    'set -l c_t (set_color 79C0FF -b $c_seg)' \
    'set -l c_pwd (set_color E6EDF3 -b 1F6FEB)' \
    'set -l c_git (set_color 0D1117 -b 3FB950)' \
    'set -l c_time (set_color 8B949E -b $c_seg)' \
    'set -l c_ok (set_color 3FB950)' \
    'set -l c_unavail (set_color FF7B72 -b $c_seg)' \
    'set -g tide_weather_color 79C0FF' \
    'set -g tide_tide_color 79C0FF' \
    'set -g tide_github_bg_color $c_seg' \
    'set -g tide_weather_bg_color $c_seg' \
    'set -g tide_moon_bg_color $c_seg' \
    'set -g tide_tide_bg_color $c_seg' \
    'set -g tide_left_prompt_suffix \uE0B0' \
    'set -g tide_right_prompt_prefix \uE0B2' \
    'set -g tide_right_prompt_separator_same_color \uE0B3' \
    'set -g tide_color_separator_same_color 6E7681' \
    'set -l lcap (set_color $c_seg -b $c_bg)\uE0B0$c_norm' \
    'set -l rcap (set_color $c_seg -b $c_bg)\uE0B2$c_norm' \
    'set -l rsep (set_color 6E7681 -b $c_seg)" "\uE0B3" "$c_norm' \
    '' \
    '# 1. hero-prompt.png' \
    'set -l gh_hero (__tide_report_render_github 86 75 30 9 42 pass)' \
    'set -l w_hero (__tide_report_render_weather "+22°" "+21°" "☀️" "Clear" "12km/h" (__tide_report_get_wind_arrow N hybrid) "65%" "" "" "" "%c %t %d%w")' \
    'set -l m_hero (__tide_report_get_moon_emoji "Full Moon" hybrid)' \
    'set -l t_hero (__tide_report_render_tide H "14:30" 3.2 true)' \
    'set -l hero_left "$c_pwd ~/Projects/TideReport "(set_color 1F6FEB -b 3FB950)\uE0B0"$c_git  main "(set_color 3FB950 -b $c_seg)\uE0B0"$c_gh $gh_hero $lcap"' \
    'set -l hero_mid "$c_dim ··········· $c_norm"' \
    'set -l hero_right "$rcap$c_w $w_hero$rsep$c_m$m_hero$rsep$c_t$t_hero$rsep$c_time""14:32 "' \
    'printf "%s%s%s\n%s\n" "$hero_left" "$hero_mid" "$hero_right" "$c_ok❯ $c_norm$c_dim█$c_norm" > "$out_tmp/hero-prompt.ansi"' \
    '' \
    '# 2. github-states.png' \
    'begin' \
    '    printf "%s%-16s%s%s %s %s\n" "$c_lbl" "CI Passing" "$c_norm" "$c_gh" (__tide_report_render_github 86 75 30 9 42 pass) "$lcap"' \
    '    printf "%s%-16s%s%s %s %s\n" "$c_lbl" "CI Failing" "$c_norm" "$c_gh" (__tide_report_render_github 86 75 30 9 42 fail) "$lcap"' \
    '    printf "%s%-16s%s%s %s %s\n" "$c_lbl" "CI Running" "$c_norm" "$c_gh" (__tide_report_render_github 86 75 30 9 42 pending) "$lcap"' \
    '    printf "%s%-16s%s%s %s %s\n" "$c_lbl" "Unauthenticated" "$c_norm" "$c_unavail" "…!auth" "$lcap"' \
    'end > "$out_tmp/github-states.ansi"' \
    '' \
    '# 3. weather-formats.png' \
    'begin' \
    '    set -l arrow (__tide_report_get_wind_arrow N hybrid)' \
    '    set -l w_mc (__tide_report_render_weather "+22°" "+21°" "☀️" "Clear" "12km/h" "$arrow" "65%" "" "" "" "%c %t")' \
    '    set -l w_mm (__tide_report_render_weather "+22°" "+21°" "☀️" "Clear" "12km/h" "$arrow" "65%" "" "" "" "%c %t %d%w")' \
    '    set -l w_md (__tide_report_render_weather "+22°" "+21°" "☀️" "Clear" "12km/h" "$arrow" "65%" "" "" "" "%c %t (%f) 💧%h %d%w")' \
    '    set -l w_uc (__tide_report_render_weather "+72°" "+71°" "☀️" "Clear" "7mph" "$arrow" "65%" "" "" "" "%c %t")' \
    '    set -l w_um (__tide_report_render_weather "+72°" "+71°" "☀️" "Clear" "7mph" "$arrow" "65%" "" "" "" "%c %t %d%w")' \
    '    set -l w_ud (__tide_report_render_weather "+72°" "+71°" "☀️" "Clear" "7mph" "$arrow" "65%" "" "" "" "%c %t (%f) 💧%h %d%w")' \
    '    printf "%s%-18s%s%s%s %s %s\n" "$c_lbl" "Concise (Metric)" "$c_norm" "$rcap" "$c_w" "$w_mc" "$c_norm"' \
    '    printf "%s%-18s%s%s%s %s %s\n" "$c_lbl" "Medium (Metric)" "$c_norm" "$rcap" "$c_w" "$w_mm" "$c_norm"' \
    '    printf "%s%-18s%s%s%s %s %s\n" "$c_lbl" "Detailed (Metric)" "$c_norm" "$rcap" "$c_w" "$w_md" "$c_norm"' \
    '    printf "%s%-18s%s%s%s %s %s\n" "$c_lbl" "Concise (US)" "$c_norm" "$rcap" "$c_w" "$w_uc" "$c_norm"' \
    '    printf "%s%-18s%s%s%s %s %s\n" "$c_lbl" "Medium (US)" "$c_norm" "$rcap" "$c_w" "$w_um" "$c_norm"' \
    '    printf "%s%-18s%s%s%s %s %s\n" "$c_lbl" "Detailed (US)" "$c_norm" "$rcap" "$c_w" "$w_ud" "$c_norm"' \
    'end > "$out_tmp/weather-formats.ansi"' \
    '' \
    '# 4. moon-and-tide.png' \
    'begin' \
    '    set -l phases "🌑 🌒 🌓 🌔 🌕 🌖 🌗 🌘"' \
    '    printf "%s%-20s%s%s%s %s %s\n" "$c_lbl" "Moon Phases" "$c_norm" "$rcap" "$c_m" "$phases" "$c_norm"' \
    '    set -g tide_report_units m' \
    '    printf "%s%-20s%s%s%s %s %s\n" "$c_lbl" "High Tide (Metric)" "$c_norm" "$rcap" "$c_t" (__tide_report_render_tide H "14:30" 3.2 true) "$c_norm"' \
    '    printf "%s%-20s%s%s%s %s %s\n" "$c_lbl" "Low Tide (Metric)" "$c_norm" "$rcap" "$c_t" (__tide_report_render_tide L "20:45" 0.4 true) "$c_norm"' \
    '    set -g tide_report_units u' \
    '    printf "%s%-20s%s%s%s %s %s\n" "$c_lbl" "High Tide (US)" "$c_norm" "$rcap" "$c_t" (__tide_report_render_tide H "14:30" 3.2 true) "$c_norm"' \
    '    printf "%s%-20s%s%s%s %s %s\n" "$c_lbl" "Low Tide (US)" "$c_norm" "$rcap" "$c_t" (__tide_report_render_tide L "20:45" 0.4 true) "$c_norm"' \
    'end > "$out_tmp/moon-and-tide.ansi"' \
    '' \
    '# 5. icon-themes.png' \
    'begin' \
    '    set -g tide_report_units m' \
    '    set -g tide_prompt_icon_connection "······"' \
    '    set -g tide_prompt_color_frame_and_connection 484F58' \
    '    set -g _tide_report_preview_omit_leading_ellipsis 1' \
    '    set -g _tide_report_preview_canvas_bg $c_bg' \
    '    for spec in "hybrid|Hybrid (default)" "nerd|Nerd Font Vector" "unicode|Unicode / Emoji"' \
    '        set -l p (string split "|" -- "$spec")' \
    '        set -l line (_tide_report_install_show_preview all medium normal "github,weather,moon,tide" $p[1] | string collect)' \
    '        printf "%s%-18s%s%s\n" "$c_lbl" "$p[2]" "$c_norm" "$line"' \
    '    end' \
    'end > "$out_tmp/icon-themes.ansi"' \
    > "$card_script"

fish --no-config "$card_script" "$tmp"
or begin
    echo "generate_prompt_previews.fish: ANSI card generation failed" >&2
    command rm -rf "$tmp"
    exit 1
end

set -l cards \
    'hero-prompt|fish — TideReport v2|15|10' \
    'github-states|GitHub Module States|14|10' \
    'weather-formats|Weather Formats (Metric & US)|14|10' \
    'moon-and-tide|Moon Phases & NOAA Tides|14|10' \
    'icon-themes|Icon Themes (Selectable in Wizard)|14|12'

set -l written_paths
for spec in $cards
    set -l parts (string split "|" -- $spec)
    set -l slug $parts[1]
    set -l title $parts[2]
    set -l fsize $parts[3]
    set -l spacing $parts[4]
    set -l ansi_file "$tmp/$slug.ansi"
    set -l png_file "$out_dir/$slug.png"

    python3 "$converter" "$ansi_file" "$png_file" \
        --font "$_preview_font_family" \
        --font-size "$fsize" \
        --bg "$card_bg" \
        --line-spacing "$spacing" \
        --frame \
        --title "$title"
    or begin
        echo "generate_prompt_previews.fish: PNG render failed for $slug" >&2
        command rm -rf "$tmp"
        exit 1
    end
    set -a written_paths "$png_file"
end

command rm -rf "$tmp"
echo "Wrote "(count $written_paths)" showcase PNG(s) via PangoCairo to $out_dir:"
printf '  %s\n' $written_paths

if test $open_when_done -eq 1
    if command -sq xdg-open
        xdg-open "$out_dir" >/dev/null 2>&1 &
    else if command -sq open
        open "$out_dir"
    end
end
exit 0
