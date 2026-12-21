## TideReport :: GitHub Prompt Item
##
## Thin entry point; helpers live in _tide_report_github_*.fish modules.

function _tide_item_github --description "Displays GitHub stats"
    set -l _dir (status dirname)
    if not functions -q __tide_report_lock_acquire
        source "$_dir/_tide_report_lock_helpers.fish"
    end
    if not functions -q __tide_report_github_path_within
        source "$_dir/_tide_report_github_context.fish"
    end
    if not functions -q __tide_report_parse_github
        source "$_dir/_tide_report_github_parse.fish"
    end

    set -l context (__tide_report_github_context)
    test (count $context) -ge 6; or return 0

    set -l api_slug $context[1]
    set -l cache_key $context[2]
    set -l cache_dir $context[3]
    set -l cache_file $context[4]
    set -l git_dir $context[6]
    set -l branch (__tide_report_github_branch_from_head "$git_dir")
    set -l ci_cache_file (__tide_report_github_ci_cache_file "$cache_dir" "$cache_key" "$branch")
    set -l refresh_seconds 30
    set -q tide_report_github_refresh_seconds; and set refresh_seconds $tide_report_github_refresh_seconds
    set -l timeout_ms 6000
    set -q tide_report_service_timeout_millis; and set timeout_ms $tide_report_service_timeout_millis
    set -l timeout_sec (math --scale=0 "$timeout_ms / 1000")
    set -l show_ci true
    set -q tide_report_github_show_ci; and set show_ci $tide_report_github_show_ci
    set -l ci_expire_seconds 180
    set -q tide_report_github_ci_expire_seconds; and set ci_expire_seconds $tide_report_github_ci_expire_seconds
    set -l unavail_color red
    set -q tide_report_github_unavailable_color; and set unavail_color $tide_report_github_unavailable_color

    set -l clean_key (string replace -a -r '[^a-zA-Z0-9_]' '_' "$cache_key")
    set -l ci_lock_var ""
    if test -n "$branch"
        set -l branch_safe (string replace -a -r '[^a-zA-Z0-9_]' '_' "$branch")
        set ci_lock_var "github_ci_"$clean_key"_"$branch_safe
    end

    set -l trigger_fetch false
    set -l trigger_ci_fetch false
    set -l output_valid false
    set -l cached_ci_state none
    set -l ci_age -1
    if test "$show_ci" = true; and test -f "$ci_cache_file"
        set cached_ci_state (__tide_report_github_read_ci_state "$ci_cache_file")
        test -n "$cached_ci_state"; or set cached_ci_state none
        set -l rel_ci (path mtime -R -- "$ci_cache_file" 2>/dev/null)
        if string match -qr '^-?[0-9]+$' -- "$rel_ci"
            set ci_age $rel_ci
        end
    end
    set -l ci_refresh_seconds (__tide_report_github_ci_effective_refresh "$cached_ci_state" "$ci_lock_var")

    if test -f "$cache_file"
        set -l age (path mtime -R -- "$cache_file" 2>/dev/null)
        if not string match -qr '^-?[0-9]+$' -- "$age"; or test $age -gt $refresh_seconds
            set trigger_fetch true
        end
        set output_valid true
    else
        set trigger_fetch true
    end

    if test "$show_ci" = true
        if test "$ci_age" -ge 0
            if test $ci_age -gt $ci_refresh_seconds
                set trigger_ci_fetch true
            end
        else
            set trigger_ci_fetch true
        end
    end

    if test "$trigger_fetch" = true
        set -l lock_var "github_$clean_key"
        if __tide_report_lock_acquire "$lock_var" "" 120
            mkdir -p "$cache_dir"
            if not functions -q __tide_report_spawn_github_fetch
                source "$_dir/_tide_report_spawn_helpers.fish"
            end
            __tide_report_spawn_github_fetch "$api_slug" "$cache_file" "$timeout_sec" "$lock_var"
        end
    end

    if test "$trigger_ci_fetch" = true; and test -n "$branch"
        if __tide_report_lock_acquire "$ci_lock_var" "" 120
            mkdir -p "$cache_dir"
            if not functions -q __tide_report_spawn_github_ci_fetch
                source "$_dir/_tide_report_spawn_helpers.fish"
            end
            __tide_report_spawn_github_ci_fetch "$api_slug" "$branch" "$ci_cache_file" "$timeout_sec" "$ci_lock_var"
        end
    end

    set -l ci_fetch_in_flight false
    if test "$show_ci" = true; and test -n "$ci_lock_var"
        __tide_report_lock_held "$ci_lock_var"; and set ci_fetch_in_flight true
    end

    if test "$output_valid" = true
        set -l ci_display_state none
        if test "$show_ci" = true
            set ci_display_state (__tide_report_github_ci_display_state "$cached_ci_state" $ci_age $ci_refresh_seconds $ci_expire_seconds $ci_fetch_in_flight)
            __tide_report_parse_github "$cache_file" --ci-cache "$ci_cache_file" --ci-state "$ci_display_state"
        else
            __tide_report_parse_github "$cache_file"
        end
    else
        set -l unavail (__tide_report_github_unavailable_display "$cache_file")
        set -l c_unavail (set_color $unavail_color)
        _tide_print_item github "$c_unavail$unavail"
    end
end
