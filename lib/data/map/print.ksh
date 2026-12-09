# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base
shlibs.import data.map.ismap

# See print.  The default's __data_map_print_emit, given the keys of a ksh93 map.
__data_map_print() {
    (( $# >= 1 && $# <= 2 )) || return 2
    data.map.ismap "$1" || return 2
    [[ -z $2 ]] || shlibs.isvarname "$2" || return 2
    eval "__data_map_print_emit \"\$1\" \"\$2\" \"\${!$1[@]}\""
}
