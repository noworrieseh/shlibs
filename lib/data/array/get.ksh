# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array._int shell.retvar

# See get.  ksh93: native arrays, as get.bash; the working values are globals (__dag_*), so no frame.
__data_array_get() {
    [ $# -ge 2 ] && [ $# -le 3 ] || return 2
    data.array.isarray "$1" || return 2
    __dag_i=$2
    case $__dag_i in
        [0123456789]|[123456789][0123456789]|-[123456789]) ;;
        *) __data_array_int "$__dag_i" __dag_i; [ $? -lt 2 ] || return 2 ;;
    esac
    eval "__dag_n=\${#$1[@]}"
    (( __dag_i >= 0 )) || (( __dag_i += __dag_n ))
    if (( __dag_i < 0 || __dag_i >= __dag_n )); then
        [ -z "$3" ] || shell.retvar "$3" ""
        return 1
    fi
    eval "__dag_v=\${$1[__dag_i]}"
    shell.retvar "$3" "$__dag_v"
}
