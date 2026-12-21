# TideReport — Agent & Contributor Guidelines

TideReport is a **Fish 4.0+** plugin for the [Tide](https://github.com/IlanCosman/tide) prompt adding four modular prompt items (`github`, `weather`, `moon`, `tide`) and the `tide-report` management CLI. No Bash or POSIX shell scripts for plugin runtime code.

## Zero-Lag & Zero-Fork Warm Prompt Contract

- **Never block the prompt.** Prompt items must never invoke synchronous network calls (`curl`, `gh auth status`), `git` commands, or slow I/O on the prompt render path.
- **Zero external forks on warm cache.** Warm-cache prompt renders should use Fish builtins only: `path mtime -R` for file/lock age, soft redirection `<?` for sidecar files, `string` and `math --scale-mode=round` for parsing/formatting.
- Background work runs via detached `command fish --no-config -c '...' &; disown` in `_tide_report_spawn_helpers.fish`. Never background a Fish function with `my_func &`.
- Offline exception: the `local` moon provider has no network I/O and may compute synchronously on cache miss/expiry, releasing its lock immediately and returning the freshly computed phase.
- Two cache timers: **refresh** (show stale data, trigger background fetch) and **expire** (show unavailable text, trigger background fetch).

## Fish 4.0+ Conventions & Pitfalls

- **`functions/*.fish` definitions only:** Every file under `functions/` must contain only `function ... end` definitions—never top-level `if`, `source`, `set`, `return`, or `exit`. Rely on Fish autoloading and helper functions.
- **Safe `set_color` interpolation:** `(set_color ...)` expands to 0 elements when output is empty (e.g., `TERM=dumb`), and `(set_color red)"$text"` drops `$text` via Cartesian product. Always store color output first:
  ```fish
  set -l c (set_color $color)
  set -l out "$c$text"
  ```
- **Color argument order:** Be consistent—either `set_color -b BG FG` or `set_color FG -b BG`.
- **Variable scoping:** `set -l var val` inside an `if`/`while`/`for` block creates an inner shadow. Pre-declare `set -l var ""` before the block and reassign with `set var val`.
- **Variadic arguments:** Never write `--argument-names timeout_sec argv` (binds only one word to `argv`). Forward `$argv[2..-1]` instead.
- **Avoid Bash-isms:** No `[[ ]]`, `$(( ))`, `${var}`, `` `cmd` ``, `VAR=val`, `export`, or `$?`. Use `test`, `math`, `$var`, `(cmd)`, `set -l/-g/-gx/-U`, and `$status`.
- **Concatenation:** `$var` followed by alphanumerics merges into one name; `$var(cmd)` indexes a list. Quote `"$var"` or use `string join ''`.
- **Modern Fish 4.0+ builtins:** Prefer `status dirname`, `path mtime -R`, `path is -f/-d`, `read -l ... <? "$file"`, `string match -rg --max-matches=1`, and `math --scale=N --scale-mode=round`.
- **Redirect both streams for `gh auth status`:** Use `gh auth status -h github.com >/dev/null 2>&1` (never inside the prompt path; only inside timed background workers or CLI commands).
- **Validate HTTP bodies before `jq`:** Use `curl -s -f` and `jq -e 'type == "object"'` so rate-limit plain text never prints `jq: parse error`.
- **Never write `set -U` in `conf.d/tide_report.fish`:** Apply user universals only during install/update/configure events.

## Naming, Config & Fisher Contract

| Kind | Pattern | Example |
| :--- | :--- | :--- |
| Tide prompt item | `_tide_item_<name>` | `_tide_item_weather` |
| Shared/public helper | `_tide_report_<name>` | `_tide_report_has_nerd_font` |
| Private helper | `__tide_report_<name>` | `__tide_report_parse_weather` |
| Plugin config | `tide_report_<module>_<option>` | `tide_report_weather_format` |
| Tide item colors | `tide_<item>_color`, `tide_<item>_bg_color` | `tide_weather_color` |

- **Fisher events:** `conf.d/tide_report.fish` defines `--on-event tide_report_install`, `tide_report_update`, and `tide_report_uninstall` handlers matching the `conf.d/` basename.
- **Version single source of truth:** `_tide_report_version` in `conf.d/tide_report.fish` (no `v` prefix). User-Agent is derived as `tide-report/$_tide_report_version`.
- **README parity:** Every configuration variable must be documented in `README.md` with description and default value.
- **Minimal dependencies:** Prefer Fish builtins and existing tools (`curl`, `jq`, `gh`). `moon` (`local`) requires neither `curl` nor `jq`.

## Backlog & Git Hygiene

- Track all work and future ideas in the single file [docs/BACKLOG.md](docs/BACKLOG.md). Do not create ad-hoc TODO files or per-phase markdown trees.
- Always rename or move files with `git mv <old> <new>` to preserve Git history.
- For releases, follow the on-demand `release` skill (`.agents/skills/release/SKILL.md`).
- **Commit message format:**
  1. Imperative subject ≤140 chars; optional `feat:` / `fix:` / `chore:` / `docs:` / `refactor:` prefix.
  2. Blank line, then bullet changeset (one bullet per logical change, paths in backticks).
  3. Blank line, then one closing sentence on why/impact.
  - Staged changes only. No secrets or `.env*` contents. No `Co-authored-by`.

## Verification

Before considering any change done:

```fish
fish -n conf.d/*.fish functions/*.fish completions/*.fish scripts/*.fish
fish scripts/run_tests_isolated.fish
```

Always keep `scripts/run_tests_isolated.fish` isolated so `set -U` inside tests never touches the developer's real Fish universal variables. Never pass `--no-config` to the inner `fish` executing Fishtape, and never override `XDG_CONFIG_HOME` mid-test-file. Keep date/time handling compatible with both GNU `date` (Linux) and BSD `date` (macOS).
