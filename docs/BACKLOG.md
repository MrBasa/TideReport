# TideReport Backlog

Single source of truth for active modernization work and deferred ideas.

## Active Modernization Plan

### Phase 1 — Git Commit History Cleanup
- [x] Create and verify full pre-rewrite backup bundle and `refs/backups/pre-rewrite/` refs.
- [x] Rebuild 232 noisy commits into 17 clean linear milestone commits preserving exact trees at all 13 tags (`v1.0.0`..`v1.7.0`, `v1`).
- [x] Verify 0-byte diff against original `HEAD` and every release tag.

### Phase 2 — Antigravity Migration, Single Backlog, Cruft Removal & Test Harness
- [x] Replace `.cursor/` and `.cursorrules` with `AGENTS.md` and `.agents/skills/release/SKILL.md`.
- [x] Replace multi-file `docs/README.md`, `docs/backlog/`, and `docs/archive/` with this single `docs/BACKLOG.md`.
- [x] Remove committed bytecode (`scripts/__pycache__/`), scratch cache (`test/cache/`), untracked `scripts/.preview-venv/` and `tmp/`, duplicate fixtures, and 1-line test shims.
- [x] Consolidate test runners into `test/helpers/runners/` and update `.gitignore` / `.gitattributes`.
- [x] Repair `scripts/run_tests_isolated.fish` so Fishtape reports real `1..N` counts without `rg`, remove mid-test `XDG_CONFIG_HOME` overrides, and speed up SunCalc fixture parsing to a single `jq` stream.

### Phase 3 — Critical Bugs & Prompt-Path Blocking Fixes
- [x] Remove synchronous `gh auth status` from the GitHub prompt path; classify auth errors in timed background fetches via `$cache_file.err`.
- [x] Remove `git` subprocess fallback outside repos and cache GitHub context by exact `$PWD` (positive + negative results + worktree `commondir`).
- [x] Fix `__tide_report_spawn_config_lines` (`$argv` + list escaping + `-gx`/`-g`) and launch detached workers without temp `spawn-*.fish` files.
- [x] Fix `local` moon first-render unavailable bug, remove shell-level `--on-process-exit` lock leak, and drop `jq` from `local` moon writes.
- [x] Capture `(set_color ...)` into locals before concatenation across all items/renderers and remove `TIDE_REPORT_TEST` branching from `__tide_report_render_github`.
- [x] Fix `tide-report bug-report` health-check stdout arg, preview `-g tide_report_weather_format` leak, wizard item deselection, `__tide_report_lock_held` TTL/`and` bug, `ip-location` `$fish_pid` gate, and `wttr` overwriting `local` moon cache.

### Phase 4 — Hybrid Symbol Migration & Static PangoCairo Previews
- [x] Add `_tide_report_has_nerd_font` (re-checked on install, update, configure, and doctor) with friendly Unicode fallback notice when missing.
- [x] Migrate symbols to Row 1 Hybrid GitHub (``, `⭐`, ``, `👀`, ``, ``, `✅`/`❌`/`⏳` with Unicode fallbacks), full-color Weather/Moon/Tide emojis, and Option A high-contrast vector arrows (gold wind, green High / orange Low tide).
- [x] Add legacy v1.x default symbol migration on update while preserving user customizations; remove 55-glyph PUA regex and retired symbol color vars.
- [x] Replace `termtosvg` / `VHS` / SVG+Pillow preview stack with a single ~100-line `PangoCairo` renderer and regenerate all 11 PNGs under `docs/assets/prompt-previews/`.

### Phase 5 — Zero-Subprocess Hot Path, Fish 4.0+ Modernization & Autoloading
- [x] Switch cache and lock age checks to `path mtime -R` (dropping `date +%s` and lock `ts` files).
- [x] Use pure-Fish `<?` sidecar readers for `moon` (no `jq` needed for `local`), `weather` (`.fields` sidecar + conditional sunrise/sunset formatting + single-`jq` providers), and `tide` (`.schedule` sidecar + deferred URL build + `math --scale-mode=round`).
- [x] Make `conf.d/tide_report.fish` zero-work at startup (inline moon constants, remove `set -U` writes and `_tide_report_defaults.fish` sourcing from startup).
- [x] Remove all top-level imperative code from `functions/*.fish`, simplify autoloading (delete `__tide_report_*_load_*` wrappers and `-` sentinels), add `completions/tide-report.fish`, and update `README.md` for Fish 4.0+.

### Phase 6 — Test Suite Overhaul & CI Hardening
- [x] Fold legacy top-level `test/unit/{github,moon,tide,weather}.fish` and `render_*.fish` into `test/unit/<module>/`.
- [x] Replace hollow assertions in `global_prompt_warning.fish` and `install_show_preview.fish`.
- [x] Add regression tests for `TERM=dumb`, background worker env propagation, zero-fork warm renders, `local` moon first render, `bug-report` stdout, wizard deselection, Nerd Font detection/migration, and `README.md` config table parity.
- [x] Update `.github/workflows/test.yml` to lint with `fish -n`, run `RUN_SLOW_TESTS: 1` on push/PR, and move live network checks to scheduled/manual runs.

### v2.0.0 Polish & Release Prep
- [x] Switch default open-issues icon to compact Material Design bug (`󰃤`) and add three selectable icon themes (`hybrid`, `nerd`, `unicode`) synced via `tide_report_icon_theme`.
- [x] Revamp interactive wizard with state-aware Enter-to-keep defaults, icon theme selector, inline dep/auth badges, NOAA tide station setup/validation, `configure` quick-edit menu, and atomic save after final live preview.
- [x] Replace bare single-line preview strips with 5 framed multi-state showcase cards (`hero-prompt`, `github-states`, `weather-formats`, `moon-and-tide`, `icon-themes`) and revamp `README.md` with collapsible config tables.

---

## Future / Icebox (Unscheduled)

### Worldwide Tide Predictions (Research Spike)
- Tide data is currently **US-only** via NOAA `datagetter` (`tide_report_tide_station_id`).
- Unlike moon phase (global astronomy), tides depend on local bathymetry/harmonics (M2, S2, K1, …), so a pure-Fish formula is not accurate enough for production.
- **Options to compare if pursued:**
  - *Global tide API* (e.g., WorldTides, Stormglass): small diff reusing async/cache/parse pattern, but adds API keys, rate limits, and ToS constraints.
  - *Bundled harmonics + helper* (XTide / libtcd / pyTMD): offline global coverage, but large data footprint and new binary/packaging dependencies across Linux/macOS.
- **Suggested architecture if pursued:** Introduce `tide_report_tide_provider` (`noaa` | …) normalizing output into the existing JSON/schedule cache shape consumed by `__tide_report_parse_tide`.

### Optional Low-Priority Enhancements
- **`tide-report reload` subcommand:** Thin wrapper around `tide reload` (only add if users report confusion; `doctor` and `README.md` already mention `tide reload`).
- **Selective cache clear on update:** Clear per-module or schema-versioned caches on `fisher update` instead of `rm -rf ~/.cache/tide-report`.
- **GitHub stats expire tier:** Add an expire threshold for repo stats (stars/forks/watchers/issues/PRs) only if stale stats become a reported problem (CI already expires).
