# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array.global
shlibs.import data.array.append data.array.length data.array.get
shlibs.import data.array.clear
shlibs.import ext.fs.remove
# module state: data.array arrays made once, when the module is loaded (only data.array.global and
# data.array.local make arrays)
for __shlibs_arr in __fs_file_cleanup_paths; do
    data.array.isarray "$__shlibs_arr" || data.array.global "$__shlibs_arr"
done
unset __shlibs_arr
# The paths to remove: one array for the shell, made when the module is first loaded (data.array.append
# needs an existing array).
data.array.clear __fs_file_cleanup_paths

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
        data.array.append __fs_file_cleanup_paths "$__fcl_p"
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
        ext.fs.remove -r "$__fcl_p"
    done
}
