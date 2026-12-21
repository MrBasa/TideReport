## Optional live network validation: local moon model vs official U.S. Naval Observatory (USNO)
## Astronomical Applications API (https://aa.usno.navy.mil/api/moon/phases/year).

if not set -q RUN_NETWORK_TESTS; or test "$RUN_NETWORK_TESTS" != "1"
    exit 0
end

source (status dirname)/../helpers/setup.fish
source (status dirname)/../../functions/_tide_report_moon_math.fish
source (status dirname)/../../functions/_tide_report_provider_moon_local.fish

set -l year (command date -u +%Y)
set -l url "https://aa.usno.navy.mil/api/moon/phases/year?year=$year"
set -l json (curl -s -f --max-time 15 "$url")
set -l curl_status $status

set -l valid_json 1
if test $curl_status -eq 0; and test -n "$json"
    printf '%s' "$json" | jq -e 'type == "object" and (.phasedata | type == "array") and (.phasedata | length) >= 48' >/dev/null 2>&1
    set valid_json $status
end

@test "USNO moon phases API returns valid JSON for current UTC year" (
    echo $valid_json
) -eq 0

set -l phase_tolerance 0.001
set -l checked 0
set -l failed 0

if test $valid_json -eq 0
    printf '%s' "$json" | jq -r '
        def pad2: tostring | if length == 1 then "0" + . else . end;
        def expected_frac:
            if . == "New Moon" then 0
            elif . == "First Quarter" then 0.25
            elif . == "Full Moon" then 0.5
            elif . == "Last Quarter" then 0.75
            else -1
            end;
        .phasedata[]
        | "\(.year)-\(.month | pad2)-\(.day | pad2) \(.time)" as $ts
        | ($ts | strptime("%Y-%m-%d %H:%M") | mktime) as $unix
        | "\($unix)\t\($ts) UTC\t\(.phase)\t\(.phase | expected_frac)"
    ' 2>/dev/null | while read -l -d \t unix utc expected_phase expected_fraction
        set checked (math "$checked + 1")

        if test "$expected_fraction" -lt 0
            echo "USNO entry $checked ($utc): unexpected phase name '$expected_phase'" >&2
            set failed (math "$failed + 1")
            continue
        end

        set -l got_fraction (__tide_report_moon_phase_fraction_from_unix $unix)
        if test -z "$got_fraction"
            echo "USNO entry $checked ($utc, $expected_phase): empty phase_fraction" >&2
            set failed (math "$failed + 1")
            continue
        end

        set -l raw_diff (math "abs(($got_fraction) - ($expected_fraction))")
        set -l phase_diff (math "min($raw_diff, 1 - $raw_diff)")
        if test (math "$phase_diff - $phase_tolerance") -gt 0
            echo "USNO entry $checked ($utc, $expected_phase): phase_fraction diff $phase_diff exceeds $phase_tolerance" >&2
            set failed (math "$failed + 1")
            continue
        end

        for offset in -43200 0 43200
            set -l check_unix (math "$unix + $offset")
            set -l got_phase (__tide_report_moon_phase_from_unix $check_unix)
            if test "$got_phase" != "$expected_phase"
                echo "USNO entry $checked ($utc, offset $offset): expected '$expected_phase', got '$got_phase'" >&2
                set failed (math "$failed + 1")
            end
        end
    end
else
    set failed 1
end

if test $checked -lt 48
    echo "Expected >=48 USNO primary phases for $year, checked $checked" >&2
    set failed (math "$failed + 1")
end

@test "local moon math matches live USNO primary phases within 0.001 (~42 min) and exact labels at -12h/0h/+12h" (
    test $failed -eq 0
    echo $status
) -eq 0
