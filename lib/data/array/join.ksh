# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray shell.retvar

# See join.  ksh93: a separator of one character or none is "${NAME[*]}" with IFS set to it, in a
# function with a local IFS of its own; a longer one joins the elements in a loop, on the positional
# parameters (set -- in a POSIX function changes only its own).
__data_array_join_ifs() {
    local IFS=$2
    eval "__daj_r=\"\${$1[*]}\""
}
__data_array_join() {
    [ $# -ge 2 ] && [ $# -le 3 ] || return 2
    data.array.isarray "$1" || return 2
    if (( ${#2} <= 1 )); then
        __data_array_join_ifs "$1" "$2"
        shell.retvar "$3" "$__daj_r"
        return
    fi
    __daj_s=$2 __daj_o=$3
    eval "set -- \"\${$1[@]}\""
    __daj_r=${1-}
    (( $# == 0 )) || shift
    for __daj_e in "$@"; do
        __daj_r=$__daj_r$__daj_s$__daj_e
    done
    shell.retvar "$__daj_o" "$__daj_r"
}
