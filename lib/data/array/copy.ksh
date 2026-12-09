# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array.global

# See copy.  ksh93: data.array.global DST with SRC's elements.
__data_array_copy() {
    [ $# -eq 2 ] || return 2
    data.array.isarray "$1" || return 2
    shlibs.isvarname "$2" || return 2
    eval "data.array.global \"\$2\" \"\${$1[@]}\""
}
