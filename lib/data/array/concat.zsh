# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

__data_array_concat() {
    setopt localoptions noksharrays
    (( $# >= 2 )) || return 2
    data.array.isarray "$1" || return 2
    local __adc_dst=$1 __adc_src __adc_srcname
    shift
    for __adc_src in "$@"; do
        data.array.isarray "$__adc_src" || return 2
    done
    for __adc_src in "$@"; do
        __adc_srcname=$__adc_src
        eval "$__adc_dst+=(\"\${(@P)__adc_srcname}\")"
    done
}
