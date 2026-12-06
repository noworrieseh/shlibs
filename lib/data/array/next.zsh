# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.array.next ITER INDEXVAR VALVAR   the index and value of the next element of the cursor ITER
# (data.array.iter) into INDEXVAR and VALVAR; status 0 got one, 1 no more (the cursor is dropped),
# 2 bad name or argument count, no such cursor, or the array was undeclared (see next).
# zsh (arrays start at 1, so the subscript is INDEX + 1): see next.bash.  The length is read live.
shlibs.import data.array.isarray
__data_array_next() {
    setopt localoptions noksharrays
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" "$2" "$3" || return 2
    [ "$1" != "$2" ] && [ "$1" != "$3" ] || return 2     # a result would replace the cursor
    local __data_array_next_s=${(P)1} __data_array_next_a __data_array_next_i __data_array_next_n __data_array_next_v
    [[ -n $__data_array_next_s ]] || return 2
    __data_array_next_a=${__data_array_next_s% *}; __data_array_next_i=${__data_array_next_s#* }
    __data_array_next_n=${(P)#__data_array_next_a}
    if (( __data_array_next_i >= __data_array_next_n )); then
        data.array.isarray "$__data_array_next_a" || return 2
        unset "$1"
        return 1
    fi
    __data_array_next_v=${${(P)__data_array_next_a}[__data_array_next_i + 1]}
    typeset -g "${1}=$__data_array_next_a $((__data_array_next_i + 1))"
    typeset -g "${2}=$__data_array_next_i"
    typeset -g "${3}=$__data_array_next_v"
}
