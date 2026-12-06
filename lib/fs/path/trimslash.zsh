# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

__fs_path_trimslash() {
    setopt localoptions extendedglob
    [[ -n "$1" ]] || return 1
    local __p="$1"
    [[ "$__p" != "/" ]] && __p="${__p%%(/##)}"
    [[ -z "$__p" && "$1" == /* ]] && __p="/"
    shlibs.retvar "$2" "$__p"
}
