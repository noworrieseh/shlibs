# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See ismap.  ksh93 maps are native associative arrays (DESIGN.md, "ksh93").  ${@NAME} gives a variable's
# attributes without a command substitution: "typeset -A " for a map, empty or not ("typeset -r -A "
# read-only).  About 5 us a NAME.  Scratch values are globals (__dmi_*): no `local`, no frame.
__data_map_ismap() {
    (( $# > 0 )) || return 2
    __dmi_r=0
    for __dmi_n in "$@"; do
        shlibs.isvarname "$__dmi_n" || return 2
        eval "__dmi_f=\${@$__dmi_n}"
        case $__dmi_f in *-A\ *) ;; *) __dmi_r=1 ;; esac
    done
    return $__dmi_r
}
