source (status dirname)/../../helpers/setup.fish
source (status dirname)/../../../functions/_tide_report_provider_moon_local.fish

@test "centered buckets map exact phase centers to expected names" (
    test (__tide_report_moon_phase_name_from_fraction 0) = "New Moon"
    and test (__tide_report_moon_phase_name_from_fraction 0.125) = "Waxing Crescent"
    and test (__tide_report_moon_phase_name_from_fraction 0.25) = "First Quarter"
    and test (__tide_report_moon_phase_name_from_fraction 0.375) = "Waxing Gibbous"
    and test (__tide_report_moon_phase_name_from_fraction 0.5) = "Full Moon"
    and test (__tide_report_moon_phase_name_from_fraction 0.625) = "Waning Gibbous"
    and test (__tide_report_moon_phase_name_from_fraction 0.75) = "Last Quarter"
    and test (__tide_report_moon_phase_name_from_fraction 0.875) = "Waning Crescent"
    echo $status
) -eq 0

@test "New Moon bucket is centered across 0/1 wraparound [0.9375, 0.0625)" (
    test (__tide_report_moon_phase_name_from_fraction 0.9374) = "Waning Crescent"
    and test (__tide_report_moon_phase_name_from_fraction 0.9375) = "New Moon"
    and test (__tide_report_moon_phase_name_from_fraction 0.9999) = "New Moon"
    and test (__tide_report_moon_phase_name_from_fraction 0.0624) = "New Moon"
    and test (__tide_report_moon_phase_name_from_fraction 0.0625) = "Waxing Crescent"
    echo $status
) -eq 0

@test "Full Moon bucket is centered on 0.5 [0.4375, 0.5625)" (
    test (__tide_report_moon_phase_name_from_fraction 0.4374) = "Waxing Gibbous"
    and test (__tide_report_moon_phase_name_from_fraction 0.4375) = "Full Moon"
    and test (__tide_report_moon_phase_name_from_fraction 0.4999) = "Full Moon"
    and test (__tide_report_moon_phase_name_from_fraction 0.5624) = "Full Moon"
    and test (__tide_report_moon_phase_name_from_fraction 0.5625) = "Waning Gibbous"
    echo $status
) -eq 0

@test "Quarter buckets are centered on 0.25 and 0.75" (
    test (__tide_report_moon_phase_name_from_fraction 0.1874) = "Waxing Crescent"
    and test (__tide_report_moon_phase_name_from_fraction 0.1875) = "First Quarter"
    and test (__tide_report_moon_phase_name_from_fraction 0.3124) = "First Quarter"
    and test (__tide_report_moon_phase_name_from_fraction 0.3125) = "Waxing Gibbous"
    and test (__tide_report_moon_phase_name_from_fraction 0.6874) = "Waning Gibbous"
    and test (__tide_report_moon_phase_name_from_fraction 0.6875) = "Last Quarter"
    and test (__tide_report_moon_phase_name_from_fraction 0.8124) = "Last Quarter"
    and test (__tide_report_moon_phase_name_from_fraction 0.8125) = "Waning Crescent"
    echo $status
) -eq 0

@test "wraparound edge values (1.0 and negative) map cleanly" (
    test (__tide_report_moon_phase_name_from_fraction 1.0) = "New Moon"
    and test (__tide_report_moon_phase_name_from_fraction -0.001) = "New Moon"
    and test (__tide_report_moon_phase_name_from_fraction -0.0626) = "Waning Crescent"
    echo $status
) -eq 0

@test "empty or non-numeric phase fraction returns non-zero" (
    not __tide_report_moon_phase_name_from_fraction "" >/dev/null 2>&1
    and not __tide_report_moon_phase_name_from_fraction "invalid" >/dev/null 2>&1
    echo $status
) -eq 0
