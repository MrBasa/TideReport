## Unit test: local compact 6-term moon math vs independent high-precision
## Meeus Ch. 25/47/48 reference fixture (offline, deterministic).

source (status dirname)/../../helpers/setup.fish
source (status dirname)/../../../functions/_tide_report_moon_math.fish
source (status dirname)/../../../functions/_tide_report_provider_moon_local.fish

set -l fixture_file "$REPO_ROOT/test/fixtures/moon/meeus_reference.json"
set -l phase_tolerance 0.001
set -l illum_tolerance 0.35
set -l count 0
set -l failed 0
set -l primary_count 0
set -l primary_failed 0

if not test -f "$fixture_file"
    echo "Fixture missing: $fixture_file" >&2
    set failed 1
    set primary_failed 1
else
    jq -r '.samples[] | "\(.unix)\t\(.phase_fraction)\t\(.illumination)\t\(.phase)"' "$fixture_file" 2>/dev/null | while read -l -d \t unix expected_phase_fraction expected_illumination expected_phase_name
        set count (math "$count + 1")

        set -l got_phase_fraction (__tide_report_moon_phase_fraction_from_unix $unix)
        set -l got_illumination (__tide_report_moon_illumination_from_unix $unix)
        set -l got_phase_name (__tide_report_moon_phase_from_unix $unix)

        set -l raw_phase_diff (math "abs(($got_phase_fraction) - ($expected_phase_fraction))")
        set -l phase_diff (math "min($raw_phase_diff, 1 - $raw_phase_diff)")
        set -l illum_diff (math "abs(($got_illumination) - ($expected_illumination))")

        if test "$got_phase_name" != "$expected_phase_name"
            echo "Fixture entry $count (unix $unix): expected phase '$expected_phase_name', got '$got_phase_name'" >&2
            set failed (math "$failed + 1")
            continue
        end

        if test (math "$phase_diff - $phase_tolerance") -gt 0
            echo "Fixture entry $count (unix $unix): phase_fraction diff $phase_diff exceeds $phase_tolerance" >&2
            set failed (math "$failed + 1")
            continue
        end

        if test (math "$illum_diff - $illum_tolerance") -gt 0
            echo "Fixture entry $count (unix $unix): illumination diff $illum_diff exceeds $illum_tolerance" >&2
            set failed (math "$failed + 1")
        end
    end

    jq -r '.primary_phases[] | "\(.unix)\t\(.phase_fraction)\t\(.phase)"' "$fixture_file" 2>/dev/null | while read -l -d \t unix expected_phase_fraction expected_phase_name
        set primary_count (math "$primary_count + 1")

        set -l got_phase_fraction (__tide_report_moon_phase_fraction_from_unix $unix)
        set -l raw_phase_diff (math "abs(($got_phase_fraction) - ($expected_phase_fraction))")
        set -l phase_diff (math "min($raw_phase_diff, 1 - $raw_phase_diff)")

        if test (math "$phase_diff - $phase_tolerance") -gt 0
            echo "Primary phase $primary_count (unix $unix, $expected_phase_name): phase_fraction diff $phase_diff exceeds $phase_tolerance" >&2
            set primary_failed (math "$primary_failed + 1")
            continue
        end

        for offset in -43200 0 43200
            set -l check_unix (math "$unix + $offset")
            set -l got_name (__tide_report_moon_phase_from_unix $check_unix)
            if test "$got_name" != "$expected_phase_name"
                echo "Primary phase $primary_count (unix $check_unix, offset $offset): expected '$expected_phase_name', got '$got_name'" >&2
                set primary_failed (math "$primary_failed + 1")
            end
        end
    end
end

if test $count -eq 0
    echo "No samples found in fixture: $fixture_file" >&2
    set failed (math "$failed + 1")
end

if test $primary_count -eq 0
    echo "No primary phases found in fixture: $fixture_file" >&2
    set primary_failed (math "$primary_failed + 1")
end

@test "local moon math matches high-precision Meeus fixture across 520 samples" (
    test $failed -eq 0
    echo $status
) -eq 0

@test "local moon math matches all 2025-2026 primary phases at -12h, exact, and +12h" (
    test $primary_failed -eq 0
    echo $status
) -eq 0
