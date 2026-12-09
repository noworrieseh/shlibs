# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See append.  ksh93: NAME+=(VALUE...).
__data_array_append() {
    [ $# -ge 1 ] || return 2
    data.array.isarray "$1" || return 2
    __daa_n=$1
    shift
    (( $# == 0 )) || eval "$__daa_n+=(\"\$@\")"
    return 0
}
