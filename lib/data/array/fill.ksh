# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See fill.  ksh93: unset and typeset -a, then one assignment of the values (none: NAME stays an empty
# array; NAME=() would be a compound variable).
__data_array_fill() {
    [ $# -ge 1 ] || return 2
    data.array.isarray "$1" || return 2
    __daf_n=$1
    shift
    unset "$__daf_n"
    typeset -a "$__daf_n"
    (( $# == 0 )) || eval "$__daf_n=(\"\$@\")"
}
