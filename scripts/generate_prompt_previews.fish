#!/usr/bin/env fish
## Maintainer-only: regenerate README prompt preview PNGs via PangoCairo.
##
## Fisher installs conf.d/ and functions/ only — this script is NOT part of the plugin.
## Tune styling in scripts/prompt_preview_appearance.fish.
##
## Requirements (maintainer machine):
##   - Fish 4.0+, Python 3 with PyGObject (Pango/PangoCairo) and pycairo
##   - Nerd Font (e.g. FiraCode Nerd Font Mono) + Noto Color Emoji
##
## Usage (from repo root):
##   fish scripts/generate_prompt_previews.fish [--open]
##
## Output: docs/assets/prompt-previews/*.png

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

set -l preview_runner "$tmp/run_preview.fish"
printf '%s\n' \
    "set -g REPO_ROOT '$repo_root'" \
    'source "$REPO_ROOT/test/helpers/setup.fish"' \
    'source "$REPO_ROOT/functions/_tide_report_prompt_helpers.fish"' \
    'source "$REPO_ROOT/functions/_tide_report_github_parse.fish"' \
    'source "$REPO_ROOT/functions/_tide_item_weather.fish"' \
    'source "$REPO_ROOT/functions/_tide_item_moon.fish"' \
    'source "$REPO_ROOT/functions/_tide_report_tide_helpers.fish"' \
    'source "$REPO_ROOT/scripts/prompt_preview_appearance.fish"' \
    '__prompt_preview_apply_tide_appearance' \
    'set -g tide_report_units $argv[3]' \
    '_tide_report_install_show_preview $argv[1] $argv[2] normal' \
    > "$preview_runner"

set -l variants \
    all-medium-metric\|all\|medium\|m \
    all-medium-us\|all\|medium\|u \
    github\|github\|medium\|m \
    weather-concise-metric\|weather\|concise\|m \
    weather-medium-metric\|weather\|medium\|m \
    weather-detailed-metric\|weather\|detailed\|m \
    weather-concise-us\|weather\|concise\|u \
    weather-medium-us\|weather\|medium\|u \
    weather-detailed-us\|weather\|detailed\|u \
    moon\|moon\|medium\|m \
    tide\|tide\|medium\|m

set -l written_paths
for spec in $variants
    set -l parts (string split "|" -- $spec)
    set -l slug $parts[1]
    set -l ansi_file "$tmp/$slug.ansi"
    set -l png_file "$out_dir/$slug.png"

    fish --no-config "$preview_runner" $parts[2] $parts[3] $parts[4] > "$ansi_file" 2>/dev/null
    if test $status -ne 0; or not test -s "$ansi_file"
        echo "generate_prompt_previews.fish: capture failed for $slug" >&2
        command rm -rf "$tmp"
        exit 1
    end

    python3 "$converter" "$ansi_file" "$png_file" \
        --font "$_preview_font_family" \
        --font-size "$_preview_font_size" \
        --bg "$_preview_terminal_bg"
    or begin
        echo "generate_prompt_previews.fish: PNG render failed for $slug" >&2
        command rm -rf "$tmp"
        exit 1
    end
    set -a written_paths "$png_file"
end

command rm -rf "$tmp"
echo "Wrote "(count $written_paths)" preview PNG(s) via PangoCairo to $out_dir:"
printf '  %s\n' $written_paths

if test $open_when_done -eq 1
    if command -sq xdg-open
        xdg-open "$out_dir" >/dev/null 2>&1 &
    else if command -sq open
        open "$out_dir"
    end
end
exit 0
