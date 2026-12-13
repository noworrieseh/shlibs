# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# See _out.  ksh93's arithmetic is exact only below 2^53 (lib/m/fix/_fix.ksh): 2M + 1 and 4M - 1 for an
# f64 significand M are worked out with m._nat.
__m_fix_base __m_flt_lin

__m_flt_lin() {
    [ ${#2} -gt 15 ] || { __m_flt_lin_base "$@"; return; }
    local __mflk_r
    __m_nat_mulsmall "$2" "$1" __mflk_r
    case $3 in
        -*) __m_nat_sub "$__mflk_r" "${3#-}" "$4" ;;
        *) __m_nat_add "$__mflk_r" "$3" "$4" ;;
    esac
}
