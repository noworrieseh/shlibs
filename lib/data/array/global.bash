# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.array.global NAME [VALUE...]   create the global array NAME with the given elements.  Arrays are
# indexed from 0 in every shell, and are used only through data.array.*.
# Status 0; 1 when NAME is already taken (any variable, even declared without a value or local to a
# calling function, or an array: undeclare it first, or use data.array.clear to empty it); 2 for a bad name.
# In bash and zsh NAME is an ordinary array; in POSIX sh it is emulated (see global).
__data_array_global() {
    [ $# -ge 1 ] || return 2
    shlibs.isvarname "$1" || return 2
    typeset -p "$1" >/dev/null 2>&1 && return 1
    local __data_array_global_n=$1
    shift
    eval "$__data_array_global_n=()"
    if [ $# -gt 0 ]; then
        eval "$__data_array_global_n=(\"\$@\")"
    fi
}
