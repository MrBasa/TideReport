#!/usr/bin/env fish
## Compare local compact 6-term moon model to high-precision Meeus reference fixture.
## Run from repo root. Reads test/fixtures/moon/meeus_reference.json,
## computes local values at exact fixture timestamps, reports summary and worst diffs.
## Requires: jq, and moon math (sourced below).

set -l script_dir (status dirname)
set -l repo_root (path dirname $script_dir)
set -l fixture_file "$repo_root/test/fixtures/moon/meeus_reference.json"

if not test -f "$fixture_file"
    echo "compare_moon_fixture.fish: fixture not found: $fixture_file" >&2
    exit 1
end

source "$repo_root/functions/_tide_report_moon_math.fish"
source "$repo_root/functions/_tide_report_provider_moon_local.fish"

set -l phase_tolerance 0.001
set -l illum_tolerance 0.35
set -l total 0
set -l phase_outside 0
set -l illum_within_tol 0
set -l illum_outside_tol 0
set -l name_mismatch 0
set -l max_phase_diff 0
set -l max_illum_diff 0
set -l worst

jq -r '.samples[] | "\(.unix)\t\(.illumination)\t\(.phase_fraction)\t\(.phase)"' "$fixture_file" 2>/dev/null | while read -l -d \t unix fixture_illum fixture_phase_fraction fixture_phase
    set total (math $total + 1)
    set -l our_illum (__tide_report_moon_illumination_from_unix $unix 2>/dev/null)
    set -l our_phase_fraction (__tide_report_moon_phase_fraction_from_unix $unix 2>/dev/null)
    set -l our_phase (__tide_report_moon_phase_from_unix $unix 2>/dev/null)
    if test -z "$our_illum"
        set our_illum -999
    end
    if test -z "$our_phase_fraction"
        set our_phase_fraction -999
    end

    set -l diff (math "abs(($our_illum) - ($fixture_illum))")
    set -l raw_phase_diff (math "abs(($our_phase_fraction) - ($fixture_phase_fraction))")
    set -l phase_diff (math "min($raw_phase_diff, 1 - $raw_phase_diff)")
    if test (math "$phase_diff - $max_phase_diff") -gt 0
        set max_phase_diff $phase_diff
    end
    if test (math "$diff - $max_illum_diff") -gt 0
        set max_illum_diff $diff
    end
    if test (math "$phase_diff - $phase_tolerance") -gt 0
        set phase_outside (math $phase_outside + 1)
    end
    if test (math "$diff - $illum_tolerance") -le 0
        set illum_within_tol (math $illum_within_tol + 1)
    else
        set illum_outside_tol (math $illum_outside_tol + 1)
    end
    if test "$our_phase" != "$fixture_phase"
        set name_mismatch (math $name_mismatch + 1)
    end
    set worst $worst "$total|$unix|$fixture_illum|$our_illum|$diff|$fixture_phase_fraction|$our_phase_fraction|$phase_diff|$fixture_phase|$our_phase"
end

echo "Moon comparison (compact 6-term model vs high-precision Meeus fixture)"
echo "Fixture: $fixture_file"
echo ""
echo "Summary: $total entries"
echo "  Max phase fraction diff:           $max_phase_diff (tolerance: $phase_tolerance)"
echo "  Max illumination diff:             $max_illum_diff% (tolerance: ±$illum_tolerance%)"
echo "  Illumination within ±$illum_tolerance%:       $illum_within_tol"
echo "  Illumination outside ±$illum_tolerance%:      $illum_outside_tol"
echo "  Phase fraction outside $phase_tolerance:      $phase_outside"
echo "  Phase name mismatches:             $name_mismatch"
echo ""

if test $illum_outside_tol -gt 0; or test $phase_outside -gt 0; or test $name_mismatch -gt 0
    echo "Out-of-tolerance entries:"
    for line in $worst
        set -l parts (string split "|" -- $line)
        set -l illum_flag (test (math "$parts[5] - $illum_tolerance") -gt 0; and echo 1; or echo 0)
        set -l phase_flag (test (math "$parts[8] - $phase_tolerance") -gt 0; and echo 1; or echo 0)
        set -l name_flag (test "$parts[9]" != "$parts[10]"; and echo 1; or echo 0)
        if test $illum_flag -eq 1; or test $phase_flag -eq 1; or test $name_flag -eq 1
            echo "  entry $parts[1]  unix=$parts[2]  fixture=$parts[3]% ($parts[9])  our=$parts[4]% ($parts[10])  illum_diff=$parts[5]%  phase_diff=$parts[8]"
        end
    end
end
