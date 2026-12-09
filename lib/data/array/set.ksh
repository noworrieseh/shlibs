# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array._int

# See set.  ksh93: native arrays, as set.bash.
__data_array_set() {
    [ $# -eq 3 ] || return 2
    data.array.isarray "$1" || return 2
    __das_i=$2
    case $__das_i in
        [0123456789]|[123456789][0123456789]|-[123456789]) ;;
        *) __data_array_int "$__das_i" __das_i; [ $? -lt 2 ] || return 2 ;;
    esac
    eval "__das_n=\${#$1[@]}"
    (( __das_i >= 0 )) || (( __das_i += __das_n ))
    (( __das_i >= 0 && __das_i <= __das_n )) || return 1
    eval "$1[__das_i]=\$3"
}
