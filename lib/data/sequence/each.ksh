# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base
shlibs.import m.fix._arith

# See each.  ksh93's arithmetic is exact only below 2^53 (lib/m/DESIGN.md "ksh93: 53-bit arithmetic"):
# a sequence whose start, end and step have at most 15 digits is the default's (the walk stays below
# 2 * 10^15); a longer one is walked with exact decimal sums and comparisons (m.fix's __m_fix_sadd and
# __m_fix_scmp).
__m_fix_base __data_sequence_each

__data_sequence_each() {
    local __dse_c __dse_e __dse_t __dse_f __dse_d=1 __dse_k
    if [ $# -lt 2 ] || ! shlibs.isvarname "$1" || ! __data_sequence_split "$1" __dse_c __dse_e __dse_t ||
        { [ ${#__dse_c} -le 16 ] && [ ${#__dse_e} -le 16 ] && [ ${#__dse_t} -le 16 ]; }; then
        __data_sequence_each_base "$@"
        return
    fi
    __data_array_map_func "$2" || return 2
    type "$__data_array_map_f" >/dev/null 2>&1 || return 2
    __dse_f=$__data_array_map_f
    shift 2
    case $__dse_t in -*) __dse_d=-1 ;; esac
    # on while END is not passed: CURRENT - END is not of STEP's sign
    while __m_fix_scmp "$__dse_c" "$__dse_e" __dse_k; [ "$__dse_k" != "$__dse_d" ]; do
        "$__dse_f" "$@" "$__dse_c" || return $?
        __m_fix_sadd "$__dse_c" "$__dse_t" __dse_c
    done
    return 0
}
