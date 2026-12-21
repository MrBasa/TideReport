## Unit test: local moon math vs official U.S. Naval Observatory (USNO)
## primary moon phase timestamps for 2025–2027 (offline snapshot, deterministic).
## Source: https://aa.usno.navy.mil/api/moon/phases/year?year=YYYY

source (status dirname)/../../helpers/setup.fish
source (status dirname)/../../../functions/_tide_report_moon_math.fish
source (status dirname)/../../../functions/_tide_report_provider_moon_local.fish

set -l fixture_file "$REPO_ROOT/test/fixtures/moon/usno_primary_phases.json"
set -l phase_tolerance 0.001
set -l count 0
set -l failed 0
set -l max_phase_diff 0

if not test -f "$fixture_file"
    echo "USNO fixture missing: $fixture_file" >&2
    set failed 1
else
    jq -r '.phases[] | "\(.unix)\t\(.utc)\t\(.phase)\t\(.expected_fraction)"' "$fixture_file" 2>/dev/null | while read -l -d \t unix utc expected_phase expected_fraction
        set count (math "$count + 1")

        set -l got_fraction (__tide_report_moon_phase_fraction_from_unix $unix)
        if test -z "$got_fraction"
            echo "USNO entry $count ($utc, $expected_phase): empty phase_fraction" >&2
            set failed (math "$failed + 1")
            continue
        end

        set -l raw_diff (math "abs(($got_fraction) - ($expected_fraction))")
        set -l phase_diff (math "min($raw_diff, 1 - $raw_diff)")
        if test (math "$phase_diff - $max_phase_diff") -gt 0
            set max_phase_diff $phase_diff
        end

        if test (math "$phase_diff - $phase_tolerance") -gt 0
            echo "USNO entry $count ($utc, $expected_phase): phase_fraction diff $phase_diff exceeds $phase_tolerance (got $got_fraction, expected $expected_fraction)" >&2
            set failed (math "$failed + 1")
            continue
        end

        for offset in -43200 0 43200
            set -l check_unix (math "$unix + $offset")
            set -l got_phase (__tide_report_moon_phase_from_unix $check_unix)
            if test "$got_phase" != "$expected_phase"
                echo "USNO entry $count ($utc, offset $offset): expected '$expected_phase', got '$got_phase'" >&2
                set failed (math "$failed + 1")
            end
        end
    end
end

if test $count -lt 100
    echo "Expected >=100 USNO primary phases in fixture, found $count" >&2
    set failed (math "$failed + 1")
end

@test "local moon math matches official USNO 2025-2027 primary phases within 0.001 (~42 min) and exact labels at -12h/0h/+12h" (
    test $failed -eq 0
    echo $status
) -eq 0
