# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.array.next ITER INDEXVAR VALVAR   the index and value of the next element of the cursor ITER
# (data.array.iter) into INDEXVAR and VALVAR; status 0 got one, 1 no more (the cursor is dropped),
# 2 bad name or argument count, no such cursor, or the array was undeclared (see next).
# bash (3.2 on, so no namerefs): the array is a native array read with one eval per call; the
# length is read live, as in next.  data.array.isarray is asked only at the end, to tell a finished
# walk from an array that is gone.
shlibs.import data.array.isarray
__data_array_next() {
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" "$2" "$3" || return 2
    [ "$1" != "$2" ] && [ "$1" != "$3" ] || return 2     # a result would replace the cursor
    local __data_array_next_s __data_array_next_a __data_array_next_i __data_array_next_n __data_array_next_v
    eval "__data_array_next_s=\${$1-}"
    [[ -n $__data_array_next_s ]] || return 2
    __data_array_next_a=${__data_array_next_s% *}; __data_array_next_i=${__data_array_next_s#* }
    eval "__data_array_next_n=\${#$__data_array_next_a[@]}"
    if (( __data_array_next_i >= __data_array_next_n )); then
        data.array.isarray "$__data_array_next_a" || return 2
        unset "$1"
        return 1
    fi
    eval "__data_array_next_v=\${$__data_array_next_a[$__data_array_next_i]}"
    printf -v "$1" '%s' "$__data_array_next_a $((__data_array_next_i + 1))"
    printf -v "$2" '%s' "$__data_array_next_i"
    printf -v "$3" '%s' "$__data_array_next_v"
}
