source (status dirname)/../../helpers/setup.fish
source (status dirname)/../../../functions/_tide_report_moon_math.fish
source (status dirname)/../../../functions/_tide_report_provider_moon_local.fish

@test "moon_to_days returns exact J2000 day offset for Unix epoch" (
    __tide_report_moon_to_days 0
) = "-10957.5"

@test "moon_to_days returns numeric output for modern timestamp" (
    __tide_report_moon_to_days 1704067200 | string match -q -r '^-?[0-9]+(\.[0-9]+)?$'
    echo $status
) -eq 0

@test "moon_sun_longitude returns longitude and mean anomaly" (
    set -l vals (__tide_report_moon_sun_longitude 0.25)
    test (count $vals) -eq 2
    and string match -q -r '^-?[0-9]+([.][0-9]+)?$' -- "$vals[1]"
    and string match -q -r '^-?[0-9]+([.][0-9]+)?$' -- "$vals[2]"
    echo $status
) -eq 0

@test "moon_lunar_coords returns ecliptic longitude and bounded latitude" (
    set -l sun_vals (__tide_report_moon_sun_longitude 0.25)
    set -l vals (__tide_report_moon_lunar_coords 0.25 $sun_vals[2])
    test (count $vals) -eq 2
    and string match -q -r '^-?[0-9]+([.][0-9]+)?$' -- "$vals[1]"
    and string match -q -r '^-?[0-9]+([.][0-9]+)?$' -- "$vals[2]"
    and test (math "abs($vals[2]) - 5.2") -lt 0
    echo $status
) -eq 0

@test "moon_phase_fraction_from_unix returns normalized fraction in [0, 1)" (
    set -l v (__tide_report_moon_phase_fraction_from_unix 1704067200)
    test -n "$v"
    and string match -q -r '^[0-9]+(\.[0-9]+)?$' "$v"
    and test "$v" -ge 0
    and test "$v" -lt 1
    echo $status
) -eq 0

@test "moon_phase_fraction_from_unix handles pre-J2000 Unix epoch cleanly" (
    set -l v (__tide_report_moon_phase_fraction_from_unix 0)
    test -n "$v"
    and test "$v" -ge 0
    and test "$v" -lt 1
    echo $status
) -eq 0

@test "2024-04-08 total solar eclipse computes as New Moon with near-zero illumination" (
    set -l ts 1712600460
    set -l phase (__tide_report_moon_phase_from_unix $ts)
    set -l illum (__tide_report_moon_illumination_from_unix $ts)
    test "$phase" = "New Moon"
    and test (math "$illum - 0.5") -lt 0
    echo $status
) -eq 0

@test "2025-03-14 total lunar eclipse computes as Full Moon with near-100% illumination" (
    set -l ts 1741935300
    set -l phase (__tide_report_moon_phase_from_unix $ts)
    set -l illum (__tide_report_moon_illumination_from_unix $ts)
    test "$phase" = "Full Moon"
    and test (math "$illum - 99.5") -gt 0
    echo $status
) -eq 0

@test "2026-03-03 total lunar eclipse computes as Full Moon with near-100% illumination" (
    set -l ts 1772537880
    set -l phase (__tide_report_moon_phase_from_unix $ts)
    set -l illum (__tide_report_moon_illumination_from_unix $ts)
    test "$phase" = "Full Moon"
    and test (math "$illum - 99.5") -gt 0
    echo $status
) -eq 0

@test "moon_phase_fraction_from_unix rejects empty input cleanly" (
    __tide_report_moon_phase_fraction_from_unix "" >/dev/null 2>&1
    echo $status
) -ne 0
