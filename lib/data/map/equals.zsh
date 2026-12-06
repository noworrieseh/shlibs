# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.import data.map.ismap
__data_map_equals() {
    (( $# == 3 )) || return 2
    data.map.ismap "$1" || return 2
    [[ -n $2 ]] || return 1
    [[ -n "${${(P)1}[$2]+x}" && "${${(P)1}[$2]}" == "$3" ]]
}
