# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array._int

# See insert_at.  ksh93: two slices and the VALUEs in one assignment, as insert_at.bash.
__data_array_insert_at() {
    [ $# -ge 2 ] || return 2
    data.array.isarray "$1" || return 2
    __daia_a=$1 __daia_i=$2
    case $__daia_i in
        [0123456789]|[123456789][0123456789]|-[123456789]) ;;
        *) __data_array_int "$__daia_i" __daia_i; [ $? -lt 2 ] || return 2 ;;
    esac
    shift 2
    eval "__daia_n=\${#$__daia_a[@]}"
    (( __daia_i >= 0 )) || (( __daia_i += __daia_n ))
    (( __daia_i >= 0 && __daia_i <= __daia_n )) || return 1
    (( $# > 0 )) || return 0
    eval "$__daia_a=(\"\${$__daia_a[@]:0:__daia_i}\" \"\$@\" \"\${$__daia_a[@]:__daia_i}\")"
}
