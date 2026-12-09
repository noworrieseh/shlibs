# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.global data.map.ismap

# See copy.  ksh93: data.map.global DST, then each key of SRC (a copy of a read-only map is writable).
__data_map_copy() {
    data.map.ismap "$1" || return 2
    shlibs.isvarname "$2" || return 2
    data.map.global "$2" || return
    eval "for __dmc_k in \"\${!$1[@]}\"; do $2[\$__dmc_k]=\${$1[\$__dmc_k]}; done"
    return 0
}
