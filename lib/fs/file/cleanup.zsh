shlibs.import data.array.push data.array.length data.array.get

# fs.file.cleanup for zsh: see the default (same rules).  An EXIT trap set inside a zsh function runs
# when that function returns, not when the script exits, so the paths are removed by a zshexit hook
# (add-zsh-hook), which runs as the shell exits and leaves the script's own EXIT trap alone.
autoload -Uz add-zsh-hook
__fs_file_cleanup() {
    emulate -L zsh
    (( $# >= 1 )) || return 2
    local __fcl_p
    for __fcl_p in "$@"; do
        case $__fcl_p in ''|/|//) return 2 ;; esac
    done
    for __fcl_p in "$@"; do
        [[ "$__fcl_p" == /* ]] || __fcl_p=$PWD/$__fcl_p
        data.array.push __fs_file_cleanup_paths "$__fcl_p"
    done
    if [[ -z "${__fs_file_cleanup_set-}" ]]; then
        typeset -g __fs_file_cleanup_set=1
        add-zsh-hook zshexit __fs_file_cleanup_run
    fi
}

__fs_file_cleanup_run() {
    emulate -L zsh
    local __fcl_p __fcl_n __fcl_i
    data.array.length __fs_file_cleanup_paths __fcl_n || return 2
    for (( __fcl_i = __fcl_n - 1; __fcl_i >= 0; __fcl_i-- )); do
        data.array.get __fs_file_cleanup_paths "$__fcl_i" __fcl_p || continue
        command rm -rf -- "$__fcl_p"
    done
}
