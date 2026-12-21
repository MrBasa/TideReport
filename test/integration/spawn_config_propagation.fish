## Integration: spawn config propagation preserves -gx/-g scope and multi-element lists.

source (dirname (dirname (status filename)))/helpers/setup.fish
source "$REPO_ROOT/functions/_tide_report_spawn_helpers.fish"

@test "spawn_config_lines preserves -gx vs -g and escapes multi-element lists" (
    set -gx __tr_test_exp "Berlin, DE"
    set -g __tr_test_list "one" "two words" "three"
    set -l out (__tide_report_spawn_config_lines __tr_test_exp __tr_test_list | string collect)
    set -e __tr_test_exp
    set -e __tr_test_list
    string match -q "*set -gx __tr_test_exp 'Berlin, DE'*" "$out"
    and string match -q "*set -g __tr_test_list one 'two words' three*" "$out"
    echo $status
) -eq 0

@test "detached worker receives set -gx overrides from parent shell" (
    set -l tmp (mktemp -d)
    set -l marker "$tmp/worker.out"
    set -l helper "$tmp/write_marker.fish"
    printf 'function __tr_test_write_marker --argument-names out\n    printf "%%s|%%s\n" "$tide_report_weather_location" "$tide_time_format" > "$out"\nend\n' > "$helper"

    set -gx tide_report_weather_location "Tokyo"
    set -gx tide_time_format "%I:%M %p"
    __tide_report_spawn_call "$helper" __tr_test_write_marker "$marker"

    # Wait briefly for detached fish subprocess to finish
    for i in (seq 1 40)
        test -s "$marker"; and break
        sleep 0.05
    end
    set -l got ""
    test -f "$marker"; and read -l got < "$marker"
    command rm -rf "$tmp"
    test "$got" = "Tokyo|%I:%M %p"
    echo $status
) -eq 0
