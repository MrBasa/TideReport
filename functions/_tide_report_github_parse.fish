## TideReport :: GitHub parse and render helpers

function __tide_report_github_stats_from_json --description "Extract compact stats line from repo JSON" --argument-names cache_file
    command jq -r '[.stargazerCount,.forkCount,.watchers.totalCount,.issues.totalCount,.pullRequests.totalCount]|join(" ")' "$cache_file" 2>/dev/null
end

function __tide_report_github_read_stats_line --description "Read GitHub stats from sidecar or legacy JSON fallback" --argument-names cache_file
    if not functions -q __tide_report_github_stats_file
        source (status dirname)/_tide_report_github_context.fish
    end
    set -l stats_file (__tide_report_github_stats_file "$cache_file")
    if test -f "$stats_file"
        set -l line ""
        read -l line <? "$stats_file" 2>/dev/null
        if __tide_report_github_stats_line_valid "$line"
            echo "$line"
            return 0
        end
    end

    set -l line (__tide_report_github_stats_from_json "$cache_file")
    if __tide_report_github_stats_line_valid "$line"
        echo "$line"
        return 0
    end

    return 1
end

function __tide_report_github_ci_state_from_json --description "Normalize GitHub CI state from legacy JSON cache" --argument-names ci_cache_file
    set -l first (command jq -r 'if length > 0 then (.[0] | "\(.status) \(.conclusion)") else "" end' "$ci_cache_file" 2>/dev/null)
    if test -z "$first"; or test "$first" = "null null"
        echo none
        return 0
    end

    set -l parts (string split " " "$first")
    set -l run_status "$parts[1]"
    set -l conclusion "$parts[2]"
    if test "$run_status" = "completed"
        if test "$conclusion" = "success"
            echo pass
        else
            echo fail
        end
    else
        echo pending
    end
end

function __tide_report_github_read_ci_state --description "Read normalized GitHub CI state from sidecar or legacy JSON fallback" --argument-names ci_cache_file
    if not functions -q __tide_report_github_state_file
        source (status dirname)/_tide_report_github_context.fish
    end
    set -l state_file (__tide_report_github_state_file "$ci_cache_file")
    if test -f "$state_file"
        set -l ci_state ""
        read -l ci_state <? "$state_file" 2>/dev/null
        if __tide_report_github_ci_state_valid "$ci_state"
            echo "$ci_state"
            return 0
        end
    end

    test -f "$ci_cache_file"; or return 1
    set -l ci_state (__tide_report_github_ci_state_from_json "$ci_cache_file")
    if __tide_report_github_ci_state_valid "$ci_state"
        echo "$ci_state"
        return 0
    end

    return 1
end

function __tide_report_render_github --description "Render GitHub segment from stars/forks/watchers/issues/prs and ci_state (pass|fail|pending|none)" --argument-names stars forks watchers issues prs ci_state
    set -q stars || set stars 0
    set -q forks || set forks 0
    set -q watchers || set watchers 0
    set -q issues || set issues 0
    set -q prs || set prs 0
    set -q ci_state || set ci_state none

    set -q tide_report_github_icon; or set -l tide_report_github_icon ""
    set -q tide_report_github_icon_stars; or set -l tide_report_github_icon_stars "⭐"
    set -q tide_report_github_icon_forks; or set -l tide_report_github_icon_forks ""
    set -q tide_report_github_icon_watchers; or set -l tide_report_github_icon_watchers "👀"
    set -q tide_report_github_icon_issues; or set -l tide_report_github_icon_issues ""
    set -q tide_report_github_icon_prs; or set -l tide_report_github_icon_prs ""
    set -q tide_report_github_color_stars; or set -l tide_report_github_color_stars white
    set -q tide_report_github_color_forks; or set -l tide_report_github_color_forks 8BE9FD
    set -q tide_report_github_color_watchers; or set -l tide_report_github_color_watchers white
    set -q tide_report_github_color_issues; or set -l tide_report_github_color_issues FFB86C
    set -q tide_report_github_color_prs; or set -l tide_report_github_color_prs BD93F9

    set -l icon "$tide_report_github_icon"
    test -z "$icon"; and set icon ""
    set -l output "$icon"
    set -l c_stars (set_color $tide_report_github_color_stars)
    set -l c_forks (set_color $tide_report_github_color_forks)
    set -l c_watchers (set_color $tide_report_github_color_watchers)
    set -l c_issues (set_color $tide_report_github_color_issues)
    set -l c_prs (set_color $tide_report_github_color_prs)
    test "$stars" != 0; and set output "$output $c_stars$tide_report_github_icon_stars$stars"
    test "$forks" != 0; and set output "$output $c_forks$tide_report_github_icon_forks$forks"
    test "$watchers" != 0; and set output "$output $c_watchers$tide_report_github_icon_watchers$watchers"
    test "$issues" != 0; and set output "$output $c_issues$tide_report_github_icon_issues$issues"
    test "$prs" != 0; and set output "$output $c_prs$tide_report_github_icon_prs$prs"

    if test "$tide_report_github_show_ci" = true; and test -n "$ci_state"; and test "$ci_state" != "none"
        set -q tide_report_github_icon_ci_pass; or set -l tide_report_github_icon_ci_pass "✅"
        set -q tide_report_github_icon_ci_fail; or set -l tide_report_github_icon_ci_fail "❌"
        set -q tide_report_github_icon_ci_pending; or set -l tide_report_github_icon_ci_pending "⏳"
        set -q tide_report_github_color_ci_pass; or set -l tide_report_github_color_ci_pass "green"
        set -q tide_report_github_color_ci_fail; or set -l tide_report_github_color_ci_fail "red"
        set -q tide_report_github_color_ci_pending; or set -l tide_report_github_color_ci_pending "yellow"
        set -l c_ci ""
        set -l ci_icon ""
        switch "$ci_state"
            case pass
                set c_ci (set_color $tide_report_github_color_ci_pass)
                set ci_icon "$tide_report_github_icon_ci_pass"
            case fail
                set c_ci (set_color $tide_report_github_color_ci_fail)
                set ci_icon "$tide_report_github_icon_ci_fail"
            case "*"
                set c_ci (set_color $tide_report_github_color_ci_pending)
                set ci_icon "$tide_report_github_icon_ci_pending"
        end
        set output "$output $c_ci$ci_icon"
    end

    if test -n "$output"
        string trim "$output"
    end
end

function __tide_report_parse_github --description "Parse cached GitHub repo stats JSON and print a formatted segment"
    argparse 's/stats=' 'c/ci-cache=' 'i/ci-in-flight' 'd/ci-state=' -- $argv
    or return 1
    set -l cache_file $argv[1]
    set -l stats_line ""
    set -q _flag_stats; and set stats_line "$_flag_stats"
    set -l ci_cache_file ""
    set -q _flag_ci_cache; and set ci_cache_file "$_flag_ci_cache"
    set -l ci_fetch_in_flight false
    set -q _flag_ci_in_flight; and set ci_fetch_in_flight true
    set -l ci_display_state ""
    set -q _flag_ci_state; and set ci_display_state "$_flag_ci_state"

    if not functions -q __tide_report_github_unavailable_display
        source (status dirname)/_tide_report_github_context.fish
    end
    set -l line ""
    if test -n "$stats_line"
        set line "$stats_line"
    else
        set line (__tide_report_github_read_stats_line "$cache_file")
    end
    set -l stars ""
    set -l forks ""
    set -l watchers ""
    set -l issues ""
    set -l prs ""
    if test -n "$line"
        set -l parts (string split " " "$line")
        set stars $parts[1]
        set forks $parts[2]
        set watchers $parts[3]
        set issues $parts[4]
        set prs $parts[5]
    end

    if test -z "$stars"
        set -l unavail (__tide_report_github_unavailable_display "$cache_file")
        set -l unavail_color red
        set -q tide_report_github_unavailable_color; and set unavail_color $tide_report_github_unavailable_color
        set -l c_unavail (set_color $unavail_color)
        _tide_print_item github "$c_unavail$unavail"
        return
    end

    set -l show_ci true
    set -q tide_report_github_show_ci; and set show_ci $tide_report_github_show_ci
    set -l ci_state "none"
    if test "$show_ci" = true
        if test -n "$ci_display_state"
            set ci_state "$ci_display_state"
        else if test -n "$ci_cache_file"
            set -l parsed_ci_state (__tide_report_github_read_ci_state "$ci_cache_file")
            test -n "$parsed_ci_state"; and set ci_state "$parsed_ci_state"
            if test "$ci_fetch_in_flight" = true; and contains -- "$ci_state" pass fail none
                set ci_state pending
            end
        end
    end

    set -l out (__tide_report_render_github "$stars" "$forks" "$watchers" "$issues" "$prs" "$ci_state")
    if test -n "$out"
        _tide_print_item github "$out"
    end
end
