# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See isarray.  ksh93 arrays are native here (DESIGN.md, "ksh93").  ${@NAME} gives a variable's attributes
# without a command substitution ("typeset -a ", "typeset -r -A " ...), about 5 us; but an indexed array
# with no elements has none there, so for an empty result `typeset +p NAME` (a builtin in $(...), about
# 15 us, no fork) settles it.  Scratch values are globals (__dai_*): no `local`, no frame to pay for.
__data_array_isarray() {
    (( $# == 1 )) || return 2
    shlibs.isvarname "$1" || return 2
    eval "__dai_f=\${@$1}"
    case $__dai_f in
        *-a\ *) return 0 ;;
        ?*) return 1 ;;
    esac
    case $(typeset +p "$1") in *' -a '*) return 0 ;; esac
    return 1
}
