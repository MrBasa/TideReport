# TideReport

![Fish 4.0+](https://img.shields.io/badge/Fish-4.0%2B-blue?logo=gnu-bash&logoColor=white)
![Tide Prompt](https://img.shields.io/badge/Tide-Plugin-5FAFAF)
![Warm Cache](https://img.shields.io/badge/Warm%20Cache-0%20forks-50FA7B)
![Release](https://img.shields.io/badge/Release-v2-BD93F9)

A fast, modular extension for the [Tide](https://github.com/IlanCosman/tide) Fish shell prompt adding **GitHub**, **Weather**, **Moon Phase**, and **NOAA Tide** segments — built with pure Fish 4.0+ builtins and zero external forks on warm-cache renders.

![TideReport v2 full prompt showcase](docs/assets/prompt-previews/hero-prompt.png)

- **Zero-lag, zero-fork warm renders** — background workers refresh caches asynchronously; warm prompts read sidecar files with Fish 4.0+ builtins only (`0` calls to `date`, `jq`, `git`, `gh`, or `curl`).
- **Three selectable icon themes** — pick **Hybrid** (default), **Nerd Font Vector** (zero emoji), or **Unicode / Emoji** (no Nerd Font required).
- **Interactive setup & quick-edit CLI** — `tide-report configure` offers state-aware defaults, live previews, NOAA station validation, and atomic saving.
- **Modular & independent** — enable all four modules or just the ones you want; `moon` (`local`) requires zero external dependencies.

---

## Modules at a Glance

### GitHub (`github`)
Shows stars, forks, watchers, open issues (`󰃤`), pull requests, and the latest branch CI workflow status via `gh`. Automatically hides outside GitHub repositories.

![GitHub module states](docs/assets/prompt-previews/github-states.png)

### Weather (`weather`)
Displays current weather via **Open-Meteo** (default, no API key) or **wttr.in**, with Metric or US units, three preset formats, and customizable specifiers.

![Weather formats in Metric and US units](docs/assets/prompt-previews/weather-formats.png)

### Moon (`moon`) & Tide (`tide`)
`moon` computes lunar phase offline using a pure-Fish SunCalc model (no network, `curl`, or `jq` needed). `tide` shows the next high or low tide and water level from NOAA (US stations).

![Moon phases and NOAA tide predictions](docs/assets/prompt-previews/moon-and-tide.png)

---

## Icon Themes

TideReport ships with three cohesive icon themes, selectable in the interactive wizard or via `tide_report_icon_theme`:

![TideReport icon themes](docs/assets/prompt-previews/icon-themes.png)

- **`hybrid` (Default):** Colorful emojis for weather/moon/stars/CI paired with crisp tinted Nerd Font vectors (``, ``, `󰃤`, ``) and bold directional arrows.
- **`nerd`:** 100% uniform Nerd Font glyphs with zero emojis — ultra-compact width and consistent single-cell alignment.
- **`unicode`:** Full-color emojis with crisp colored Unicode arrows (`↓`..`↘`, `▲`/`▼`). Automatically selected on install, update, configure, and doctor when no Nerd Font is detected.

---

## Quick Start

### 1. Requirements

| Requirement | Needed By | Notes |
| :--- | :--- | :--- |
| **[Fish](https://fishshell.com/) 4.0+** & **[Fisher](https://github.com/jorgebucaran/fisher)** | All | Use `@v1` (`v1.7.0`) if you are still on Fish 3.x. |
| **`curl`** | `weather`, `tide`, `moon` (`wttr`) | Not needed for default `moon` (`local`). |
| **`jq`** | `github`, `weather`, `tide`, `moon` (`wttr`) | Not needed for default `moon` (`local`). |
| **`gh` CLI** | `github` | Authenticate with `gh auth login`. |
| **Nerd Font** *(recommended)* | `hybrid` & `nerd` themes | Optional — automatically falls back to `unicode` if absent. Packages: `ttf-firacode-nerd`, `font-fira-code-nerd-font`, or [nerdfonts.com](https://www.nerdfonts.com/font-downloads). |

### 2. Install

```fish
fisher install MrBasa/TideReport@v2
```

In an interactive terminal, the **Installation Wizard** launches automatically with:
- State-aware defaults (Enter keeps your existing settings)
- Live previews of all three icon themes (`hybrid`, `nerd`, `unicode`)
- Inline dependency & `gh auth` badges
- Interactive weather location & NOAA tide station setup with validation
- A final summary + live prompt preview before saving atomically

*(Declarative dotfiles: add `MrBasa/TideReport@v2` to `~/.config/fish/fish_plugins` and run `fisher update`. Non-interactive installs add `github`, `weather`, and `moon` with default settings.)*

### 3. `tide-report` CLI

| Command | Description |
| :--- | :--- |
| `tide-report configure` | Interactive quick-edit menu (or full walkthrough) with state-aware defaults & atomic save. |
| `tide-report doctor [--quiet]` | Check enabled items for missing tools, auth, invalid locations, or config issues (stderr). |
| `tide-report bug-report` | Print a copy-friendly environment & health snapshot for GitHub issues (stdout). |
| `tide-report --version` / `--help` | Print version or usage summary. |

Tab completions are installed via `completions/tide-report.fish`.

> **Tip:** After manual `set -U` changes, run `tide reload`. On `fisher update`, TideReport clears `~/.cache/tide-report/` to avoid stale cache schemas (items briefly show their unavailable placeholder until the first background refresh completes). The update wizard defaults to **no**; run `tide-report configure` anytime to re-open the menu.

---

## Configuration Reference

All options can be set universally (`set -U tide_report_units u`) or globally in `config.fish`. Click any section to expand its full variable table.

<details>
<summary><strong>Global Settings, Caching & Diagnostic Log</strong></summary>

#### Caching Behavior (Refresh vs. Expire)
Prompt items use two timers backed by files under `~/.cache/tide-report/`:
1. **Refresh (`..._refresh_seconds`):** Data is stale — display cached data immediately and spawn a background refresh.
2. **Expire (`..._expire_seconds`):** Data is invalid — display the unavailable placeholder (e.g., `🌊…`) and spawn a background refresh.

#### Diagnostic Log
Expected issues (missing dependencies, failed `gh` auth, API timeouts, invalid locations) are logged silently without blocking the prompt:
- **Path:** `$XDG_STATE_HOME/tide-report/tide-report.log` (fallback `~/.local/state/tide-report/tide-report.log`).

| Variable | Description | Default |
| :--- | :--- | :--- |
| `tide_report_icon_theme` | Icon theme preset: `hybrid`, `nerd`, or `unicode`. | `hybrid` *(or `unicode` if no NF)* |
| `tide_report_use_nerd_font` | Synced automatically from `tide_report_icon_theme` (`true` for `hybrid`/`nerd`, `false` for `unicode`). | `(auto)` |
| `tide_report_units` | Units for weather and tide: `m` (Metric) or `u` (US). | `m` |
| `tide_report_weather_provider` | Weather backend: `openmeteo` or `wttr`. | `openmeteo` |
| `tide_report_wttr_url` | Base URL for [wttr.in](https://wttr.in/). | `https://wttr.in` |
| `tide_report_service_timeout_millis` | Network request timeout in milliseconds. | `6000` |
| `tide_time_format` | Time format string for tide/sunrise/sunset times (shared with Tide core). | `"%H:%M"` |
| `tide_report_user_agent` | HTTP User-Agent sent to external APIs. | `tide-report/<version>` |
| `tide_report_log_expected` | Set to `0`, `false`, or `no` to disable diagnostic logging. | `1` |

</details>

<details>
<summary><strong>GitHub Module (<code>github</code>)</strong></summary>

Displays stats for the current repository when `origin` points to `github.com`. Requires `gh` to be authenticated (`!auth` indicates missing auth).

**CI Refresh Policy:**
- **Fresh** (age ≤ `tide_report_github_ci_refresh_seconds`): show cached `pass` / `fail` / `pending`.
- **Stale** or fetch in progress: show pending icon (`⏳` / ``), using `tide_report_github_ci_running_refresh_seconds`.
- **Expired** (age > `tide_report_github_ci_expire_seconds`) with no fetch running: hide CI icon while keeping repo stats.

| Variable | Description | Default |
| :--- | :--- | :--- |
| `tide_github_color` | Prompt item text color. | `white` |
| `tide_github_bg_color` | Prompt item background color. | `(theme default)` |
| `tide_report_github_icon` | Leading GitHub icon. | `` *(unicode: `📦`)* |
| `tide_report_github_icon_*` | Icons for `stars`, `forks`, `watchers`, `issues`, `prs`. | `⭐`, ``, `👀`, `󰃤`, `` |
| `tide_report_github_color_*` | Colors for `stars`, `forks`, `watchers`, `issues`, `prs`. | `white`, `8BE9FD`, `white`, `FFB86C`, `BD93F9` |
| `tide_report_github_show_ci` | Show latest workflow run for the current branch. | `true` |
| `tide_report_github_icon_ci_*` | Icons for CI states: `pass`, `fail`, `pending`. | `✅`, `❌`, `⏳` |
| `tide_report_github_color_ci_*` | Colors for CI states: `pass`, `fail`, `pending`. | `green`, `red`, `yellow` |
| `tide_report_github_refresh_seconds` | Cache lifespan for repository stats. | `30` |
| `tide_report_github_ci_refresh_seconds` | Cache lifespan for steady (`pass`/`fail`) CI status. | `60` |
| `tide_report_github_ci_running_refresh_seconds` | Cache lifespan while CI is pending or fetching. | `5` |
| `tide_report_github_ci_expire_seconds` | Age after which the CI icon hides until refreshed. | `180` |
| `tide_report_github_unavailable_text` | Text displayed when data is unavailable. | `…` *(unicode: `📦…`)* |
| `tide_report_github_unavailable_color` | Color for unavailable text. | `red` |

</details>

<details>
<summary><strong>Weather Module (<code>weather</code>)</strong></summary>

| Variable | Description | Default |
| :--- | :--- | :--- |
| `tide_weather_color` | Prompt item color. | `(theme default)` |
| `tide_weather_bg_color` | Prompt item background color. | `(theme default)` |
| `tide_report_weather_format` | Format string (see specifiers below). | `"%c %t %d%w"` |
| `tide_report_weather_wind_color` | Color for the wind direction arrow (`%d`). | `F1FA8C` |
| `tide_report_weather_location` | Location string (empty = IP auto-detect). | `""` |
| `tide_report_weather_refresh_seconds` | Background refresh trigger threshold. | `300` |
| `tide_report_weather_expire_seconds` | Age after which cached weather is invalid. | `900` |
| `tide_report_weather_language` | Two-letter language code (`wttr` provider only; Open-Meteo uses English WMO names). | `en` |
| `tide_report_weather_unavailable_text` | Text displayed when data is unavailable. | `🌦️…` *(nerd: `󰖐…`)* |
| `tide_report_weather_unavailable_color` | Color for unavailable text. | `red` |

#### Format Specifiers

| Specifier | Description | Example |
| :--- | :--- | :--- |
| `%t` | Temperature | `+22°` |
| `%f` | Feels-like temperature | `+21°` |
| `%C` | Condition text | `Clear` |
| `%c` | Condition emoji / glyph | `☀️` |
| `%w` | Wind speed | `12km/h` |
| `%d` | Wind direction arrow (direction blowing toward) | `󰁆` / `↓` |
| `%h` | Humidity | `65%` |
| `%u` | UV index | `4` |
| `%S` / `%s` | Sunrise / sunset time *(formatted only when present in format)* | `06:37` |

#### Location Rules
- **Open-Meteo (default):** `""` (IP auto-detect), place name or postal code (`Berlin`, `90210`), or `lat,lon` (`52.52,13.41`).
- **wttr.in:** `""` (IP), city (`New-York`), airport code (`lhr`), postal code, `lat,lon`, or `@domain`.

</details>

<details>
<summary><strong>Moon Module (<code>moon</code>)</strong></summary>

| Variable | Description | Default |
| :--- | :--- | :--- |
| `tide_moon_color` | Prompt item color. | `(theme default)` |
| `tide_moon_bg_color` | Prompt item background color. | `(theme default)` |
| `tide_report_moon_provider` | Backend: `local` (offline, zero deps) or `wttr`. | `local` |
| `tide_report_moon_refresh_seconds` | Background refresh trigger threshold. | `14400` |
| `tide_report_moon_expire_seconds` | Age after which cached moon data is invalid. | `28800` |
| `tide_report_moon_unavailable_text` | Text displayed when data is unavailable. | `🌙…` *(nerd: `…`)* |
| `tide_report_moon_unavailable_color` | Color for unavailable text. | `red` |

</details>

<details>
<summary><strong>Tide Module (<code>tide</code>)</strong></summary>

Uses a US **NOAA** station ID (find yours on the [NOAA Tides and Currents Map](https://tidesandcurrents.noaa.gov/map/index.html)).

| Variable | Description | Default |
| :--- | :--- | :--- |
| `tide_tide_color` | Prompt item color. | `0087AF` |
| `tide_tide_bg_color` | Prompt item background color. | `(theme default)` |
| `tide_report_tide_station_id` | NOAA station ID (`8443970` = Boston). | `"8443970"` |
| `tide_report_tide_show_level` | Show predicted water level height. | `"true"` |
| `tide_report_tide_icon` | Leading tide icon. | `🌊` *(nerd: `󰞍`)* |
| `tide_report_tide_symbol_high` | Upcoming high tide arrow. | `󰁞` *(unicode: `▲`)* |
| `tide_report_tide_symbol_low` | Upcoming low tide arrow. | `󰁆` *(unicode: `▼`)* |
| `tide_report_tide_color_high` | High tide arrow color. | `50FA7B` |
| `tide_report_tide_color_low` | Low tide arrow color. | `FFB86C` |
| `tide_report_tide_refresh_seconds` | Background refresh trigger threshold. | `14400` |
| `tide_report_tide_expire_seconds` | Age after which cached tide data is invalid. | `28800` |
| `tide_report_tide_unavailable_text` | Text displayed when data is unavailable. | `🌊…` *(nerd: `󰞍…`)* |
| `tide_report_tide_unavailable_color` | Color for unavailable text. | `red` |

</details>

<details>
<summary><strong>Manual Prompt Layout</strong></summary>

```fish
set -Ua tide_left_prompt_items github
set -Ua tide_right_prompt_items weather moon tide
tide reload
```

</details>

---

## Troubleshooting

| Symptom | Solution |
| :--- | :--- |
| Missing tools, auth, or bad station | Run `tide-report doctor` for targeted checks on enabled items. |
| Stuck on `…`, `…!auth`, or `🌊…` | Check `$XDG_STATE_HOME/tide-report/tide-report.log`, and run `gh auth login` for GitHub auth errors. |
| Weather stays unavailable on first launch | Wait a few seconds for IP auto-detect to finish, or pin `tide_report_weather_location` via `tide-report configure`. |
| Icons look misaligned after Fish 4.6 | Fish 4.6 changed default `fish_emoji_width` to `2`. Try `set -U fish_emoji_width 1` or switch to the `nerd` theme (`tide-report configure`). |
| Want to change a setting quickly | Run `tide-report configure` (quick-edit menu) or `fisher update MrBasa/TideReport@v2`. |
| Clean reinstall | Run `fisher remove MrBasa/TideReport` and then `fisher install MrBasa/TideReport@v2`. |

---

## Development & Testing

CI runs syntax lint and isolated tests (including `RUN_SLOW_TESTS=1`) on both **Ubuntu** (GNU `date`) and **macOS** (BSD `date`) on every push and PR. Live network checks run on a weekly schedule and manual `workflow_dispatch`.

```fish
fish -n conf.d/*.fish functions/*.fish completions/*.fish scripts/*.fish
fish --no-config scripts/run_tests_isolated.fish
env RUN_SLOW_TESTS=1 fish --no-config scripts/run_tests_isolated.fish
# Optional live network checks:
env RUN_NETWORK_TESTS=1 fish --no-config scripts/run_tests_isolated.fish
# Regenerate README showcase PNGs (requires Python 3 + PangoCairo + pycairo + Nerd Font + Noto Color Emoji):
fish scripts/generate_prompt_previews.fish
# Regenerate SunCalc moon fixture:
fish scripts/fetch_moon_phase_fixture.fish
# Optional pre-push hook:
cp scripts/pre-push .git/hooks/pre-push && chmod +x .git/hooks/pre-push
```

---

## Acknowledgements

- [Jorge Bucaran](https://github.com/jorgebucaran) & [Ilan Cosman](https://github.com/IlanCosman) for [Fisher](https://github.com/jorgebucaran/fisher) and [Tide](https://github.com/IlanCosman/tide).
- [Open-Meteo](https://open-meteo.com/), [wttr.in](https://github.com/chubin/wttr.in), and [NOAA](https://www.noaa.gov/) for open weather and tide data.
- [SunCalc](https://github.com/mourner/suncalc) by Vladimir Agafonkin for the local offline lunar model equations.
- _Moby Dick_, and the sweet air of the ocean breeze.

<details>
<summary><strong>Other Handy Fish Plugins</strong></summary>

- [**Fisher**](https://github.com/jorgebucaran/fisher) — lightweight Fish plugin manager
- [**Tide**](https://github.com/ilancosman/tide) — fast, modern, configurable prompt
- [**Abbreviation Tips**](https://github.com/gazorby/fish-abbreviation-tips) — reminds you of abbreviations as you type
- [**Pisces**](https://github.com/laughedelic/pisces) — auto-closes paired characters
- [**Sponge**](https://github.com/meaningful-ooo/sponge) — keeps history free of failed commands
- [**Puffer Fish**](https://github.com/nickeb96/puffer-fish) — classic `...`, `!!`, `!$` expansions
- [**Spark.fish**](https://github.com/jorgebucaran/spark.fish) — inline sparkline graphs
- [**Humantime**](https://github.com/jorgebucaran/humantime.fish) — human-readable duration formatting
- [**Plugin Git**](https://github.com/jhillyerd/plugin-git) — comprehensive Git aliases and helpers
- [**fzf.fish**](https://github.com/PatrickF1/fzf.fish) — fuzzy-finder integrations

</details>
