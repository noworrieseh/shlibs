# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See reverse.  ksh93: the elements as positional parameters, each put in front of a working array (a
# global, __darv_r), then one assignment.
__data_array_reverse() {
    [ $# -eq 1 ] || return 2
    data.array.isarray "$1" || return 2
    __darv_n=$1
    eval "set -- \"\${$1[@]}\""
    (( $# > 1 )) || return 0
    unset __darv_r
    typeset -a __darv_r
    for __darv_v in "$@"; do
        __darv_r=("$__darv_v" "${__darv_r[@]}")
    done
    eval "$__darv_n=(\"\${__darv_r[@]}\")"
    unset __darv_r
    return 0
}
