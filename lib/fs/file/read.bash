# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# fs.file.read for bash (and bash 3, zsh): see the default.  One `read -r -d ''` reads to the end of the
# file (or the first NUL); its status is 1 at end of file, which is expected and ignored.
__fs_file_read() {
    [[ -n "$1" ]] || return 1
    [[ -z "$2" ]] || shlibs.isvarname "$2" || return 2
    local __frd_s=
    if [[ "$1" == - ]]; then
        IFS= read -r -d '' __frd_s
    else
        [[ -d "$1" || ! -r "$1" ]] && return 1
        IFS= read -r -d '' __frd_s < "$1"
    fi
    shell.retvar "$2" "$__frd_s" raw
}
