# Completions for tide-report CLI

complete -c tide-report -f

# Top-level flags
complete -c tide-report -n __fish_use_subcommand -s h -l help -d "Print help message"
complete -c tide-report -n __fish_use_subcommand -s v -l version -d "Print version number"

# Subcommands
complete -c tide-report -n __fish_use_subcommand -a configure -d "Run interactive configuration wizard"
complete -c tide-report -n __fish_use_subcommand -a doctor -d "Check enabled items for missing deps or bad config"
complete -c tide-report -n __fish_use_subcommand -a bug-report -d "Print environment snapshot for GitHub issues"

# Subcommand options
complete -c tide-report -n "__fish_seen_subcommand_from doctor" -l quiet -d "Omit informational lines (warnings only)"
