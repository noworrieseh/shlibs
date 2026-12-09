# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See unshift.  ksh93: one assignment, VALUE... then the old elements.
__data_array_unshift() {
    [ $# -ge 1 ] || return 2
    data.array.isarray "$1" || return 2
    __daun_n=$1
    shift
    (( $# == 0 )) || eval "$__daun_n=(\"\$@\" \"\${$__daun_n[@]}\")"
    return 0
}
