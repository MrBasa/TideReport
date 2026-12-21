## TideReport :: Cache lock helpers
##
## Prompt rendering should not write Fish universal variables. These helpers use
## per-item lock directories under the TideReport cache instead.

function __tide_report_lock_root --description "Return the TideReport lock root"
    echo "$HOME/.cache/tide-report/locks"
end

function __tide_report_lock_path --description "Return the lock directory for a lock name" --argument-names lock_name
    echo (__tide_report_lock_root)"/$lock_name.lock"
end

function __tide_report_lock_acquire --description "Acquire a cache lock when absent or stale" --argument-names lock_name now ttl_seconds
    if not set -q ttl_seconds[1]
        if test -n "$now"
            set ttl_seconds "$now"
        else
            set ttl_seconds 120
        end
    end
    set -l lock_root (__tide_report_lock_root)
    set -l lock_dir (__tide_report_lock_path "$lock_name")

    mkdir -p "$lock_root" 2>/dev/null
    if mkdir "$lock_dir" 2>/dev/null
        return 0
    end

    set -l lock_age (path mtime -R -- "$lock_dir" 2>/dev/null)
    set -l is_stale false
    if not string match -qr '^-?[0-9]+$' -- "$lock_age"
        set is_stale true
    else if test "$lock_age" -gt "$ttl_seconds"
        set is_stale true
    end

    if $is_stale
        command rm -rf "$lock_dir" 2>/dev/null
        if mkdir "$lock_dir" 2>/dev/null
            return 0
        end
    end

    return 1
end

function __tide_report_lock_release --description "Release a cache lock" --argument-names lock_name
    command rm -rf (__tide_report_lock_path "$lock_name") 2>/dev/null
end

function __tide_report_lock_held --description "Return success when a cache lock directory exists and is within TTL" --argument-names lock_name ttl_seconds
    test -n "$lock_name"; or return 1
    set -q ttl_seconds[1]; or set ttl_seconds 120
    set -l lock_dir (__tide_report_lock_path "$lock_name")
    test -d "$lock_dir"; or return 1
    set -l lock_age (path mtime -R -- "$lock_dir" 2>/dev/null)
    string match -qr '^-?[0-9]+$' -- "$lock_age"; or return 1
    test "$lock_age" -le "$ttl_seconds"
end
