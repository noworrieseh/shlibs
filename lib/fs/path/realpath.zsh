# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# fs.path.realpath for zsh: see the default file.  The :A modifier resolves every symlink itself (no
# cd, so no chpwd hooks, and no process); the existence rules of the default are checked first.
__fs_path_realpath() {
    emulate -L zsh
    [[ -n "$1" ]] || return 1
    [[ -z "$2" ]] || shlibs.isvarname "$2" || return 2
    local __pq_r=${1:A}
    # :A leaves a link it cannot resolve (a loop) as it is
    [[ -L "$__pq_r" ]] && return 1
    # the directory that holds the last component must exist
    [[ -d "$__pq_r" || -d "${__pq_r:h}" ]] || return 1
    shell.retvar "$2" "$__pq_r"
}
