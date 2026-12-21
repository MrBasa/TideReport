## Unit: every tide_report_* default variable in _tide_report_defaults.fish is documented in README.md.

source (dirname (dirname (status filename)))/../helpers/setup.fish

@test "every default tide_report_* variable is documented in README.md" (
    set -l readme (command cat "$REPO_ROOT/README.md" | string collect)
    set -l vars (string match -ra '(?<![a-z0-9_])tide_report_[a-z0-9_]+' < "$REPO_ROOT/functions/_tide_report_defaults.fish" | sort -u)
    set -l missing
    for v in $vars
        if string match -q -- "*`$v`*" "$readme"
            continue
        end
        # Wildcard documentation groups in README.md
        if string match -q 'tide_report_github_icon_ci_*' "$v"; and string match -q '*`tide_report_github_icon_ci_*`*' "$readme"
            continue
        end
        if string match -q 'tide_report_github_color_ci_*' "$v"; and string match -q '*`tide_report_github_color_ci_*`*' "$readme"
            continue
        end
        if string match -q 'tide_report_github_icon_*' "$v"; and string match -q '*`tide_report_github_icon_*`*' "$readme"
            continue
        end
        if string match -q 'tide_report_github_color_*' "$v"; and string match -q '*`tide_report_github_color_*`*' "$readme"
            continue
        end
        set -a missing $v
    end
    if test (count $missing) -gt 0
        echo "missing from README.md: $missing"
        echo 1
    else
        echo 0
    end
) -eq 0
