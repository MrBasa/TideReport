## Consolidated unit tests for moon emoji mapping and local phase model.

source (dirname (dirname (status filename)))/../helpers/setup.fish
source "$REPO_ROOT/functions/_tide_report_provider_moon_local.fish"

@test "Full Moon returns full moon emoji" (__tide_report_get_moon_emoji "Full Moon") = "🌕"
@test "New Moon returns new moon emoji" (__tide_report_get_moon_emoji "New Moon") = "🌑"
@test "Waxing Crescent returns correct emoji" (__tide_report_get_moon_emoji "Waxing Crescent") = "🌒"
@test "First Quarter returns correct emoji" (__tide_report_get_moon_emoji "First Quarter") = "🌓"
@test "Waning Gibbous returns correct emoji" (__tide_report_get_moon_emoji "Waning Gibbous") = "🌖"
@test "Last Quarter returns correct emoji" (__tide_report_get_moon_emoji "Last Quarter") = "🌗"
@test "unknown phase returns unknown emoji" (__tide_report_get_moon_emoji "Unknown") = "❓"

@test "local model returns a known phase name" (
    set -l phase (__tide_report_moon_phase_from_unix 1704067200)
    switch "$phase"
        case "New Moon" "Waxing Crescent" "First Quarter" "Waxing Gibbous" "Full Moon" "Waning Gibbous" "Last Quarter" "Waning Crescent"
            echo 0
        case '*'
            echo 1
    end
) -eq 0
