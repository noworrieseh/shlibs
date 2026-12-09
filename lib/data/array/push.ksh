# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See push.  ksh93: the VALUEs reversed into a working array (a global, __dapu_r), then one assignment.
__data_array_push() {
    [ $# -ge 1 ] || return 2
    data.array.isarray "$1" || return 2
    __dapu_n=$1
    shift
    (( $# > 0 )) || return 0
    unset __dapu_r
    typeset -a __dapu_r
    for __dapu_v in "$@"; do
        __dapu_r=("$__dapu_v" "${__dapu_r[@]}")
    done
    eval "$__dapu_n=(\"\${__dapu_r[@]}\" \"\${$__dapu_n[@]}\")"
    unset __dapu_r
    return 0
}
