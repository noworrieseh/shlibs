# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See print.  zsh: the keys of the native array; the layout is the default's.
shlibs.base

shlibs.import data.map.ismap
__data_map_print() {
    setopt localoptions noksharrays
    (( $# >= 1 && $# <= 2 )) || return 2
    data.map.ismap "$1" || return 2
    [[ -z $2 ]] || shlibs.isvarname "$2" || return 2
    __data_map_print_emit "$1" "$2" "${(@k)${(P)1}}"
}
