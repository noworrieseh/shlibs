# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base
shlibs.import m.fix._fix

# See _flt.  ksh93's arithmetic is exact only below 2^53 (lib/m/fix/_fix.ksh).  Every significand of a
# format is below 2^53, but the exact results the operations hand to __m_flt_round can be longer (an
# f64 product has 106 bits): in ksh93 they are decimal text (_arith.ksh, the hex-float reader here), and
# __m_flt_round cuts one of 2^53 or more itself: more than 19 digits are first divided by a power of two
# with m._nat (the remainder a sticky bit) to below 2^63, then the value's two 32-bit halves
# (__m_fix_halves) give the rounded significand, which the default checks for carry, subnormals and
# overflow.  __m_flt_bitlen reads a long number from its halves too, and __m_flt_hexnum joins more than
# 13 hex digits from two halves (__m_fix_unhalves).
#
# __m_flt_isbig N   status 0 when the natural N (decimal text) is 2^53 or more
__m_flt_isbig() {
    [ ${#1} -gt 16 ] || { [ ${#1} -eq 16 ] && [[ $1 > 9007199254740991 ]]; }
}

__m_fix_base __m_flt_bitlen
__m_fix_base __m_flt_round

__m_flt_bitlen() {
    __m_flt_isbig "$1" || { __m_flt_bitlen_base "$@"; return; }
    local __mfbk_h __mfbk_l
    __m_fix_halves 0 "$1" __mfbk_h __mfbk_l
    __m_flt_bitlen_base "$__mfbk_h" "$2"
    eval "$2=\$(( $2 + 32 ))"
}

__m_flt_round() {
    __m_flt_isbig "$2" || { __m_flt_round_base "$@"; return; }
    local __mfrk_m=$2 __mfrk_e=$3 __mfrk_st=$4 __mfrk_t __mfrk_r=0 __mfrk_c=1 __mfrk_h __mfrk_l __mfrk_x __mfrk_b __mfrk_s __mfrk_k
    if [ ${#__mfrk_m} -gt 19 ]; then
        # 59 to 63 bits are left: the bits of N are floor((digits - 1) * log2(10)) + 1 to that + 4
        __mfrk_t=$(( (((${#__mfrk_m} - 1) * 1741647) / 524288) - 58 ))
        __m_nat_pow 2 "$__mfrk_t" __mfrk_x
        __m_nat_divmod "$__mfrk_m" "$__mfrk_x" __mfrk_m __mfrk_x
        [ "$__mfrk_x" = 0 ] || __mfrk_st=1
        __mfrk_e=$((__mfrk_e + __mfrk_t))
    fi
    __m_fix_halves 0 "$__mfrk_m" __mfrk_h __mfrk_l
    __m_flt_bitlen_base "$__mfrk_h" __mfrk_x
    __mfrk_x=$((__mfrk_e + __mfrk_x + 31))
    if [ "$__mfrk_x" -lt "$6" ]; then __mfrk_b=$(($6 - ($5 - 1))); else __mfrk_b=$((__mfrk_x - ($5 - 1))); fi
    # S bits are dropped, at least one: R is the top S - 32 of them (or the low half), C half a unit
    __mfrk_s=$((__mfrk_b - __mfrk_e))
    if [ "$__mfrk_s" -gt 64 ]; then
        __mfrk_m=0
    elif [ "$__mfrk_s" -ge 32 ]; then
        __mfrk_k=$((__mfrk_s - 32))
        __mfrk_m=$((__mfrk_h >> __mfrk_k))
        if [ "$__mfrk_k" -eq 0 ]; then
            __mfrk_r=$__mfrk_l __mfrk_c=2147483648
        else
            __mfrk_r=$((__mfrk_h & ((1 << __mfrk_k) - 1))) __mfrk_c=$((1 << (__mfrk_k - 1)))
            [ "$__mfrk_l" -eq 0 ] || __mfrk_st=1
        fi
    else
        __mfrk_m=$(( (__mfrk_h << (32 - __mfrk_s)) | (__mfrk_l >> __mfrk_s) ))
        __mfrk_r=$((__mfrk_l & ((1 << __mfrk_s) - 1))) __mfrk_c=$((1 << (__mfrk_s - 1)))
    fi
    if [ "$__mfrk_r" -gt "$__mfrk_c" ]; then __mfrk_m=$((__mfrk_m + 1))
    elif [ "$__mfrk_r" -eq "$__mfrk_c" ] && { [ "$__mfrk_st" = 1 ] || [ $((__mfrk_m & 1)) -eq 1 ]; }; then __mfrk_m=$((__mfrk_m + 1))
    fi
    # exact now: the default only carries, makes zero, subnormal or infinity
    __m_flt_round_base "$1" "$__mfrk_m" "$__mfrk_b" 0 "$5" "$6" "$7" "$8" "$9" "${10}" "${11}"
}

__m_flt_hexnum() {
    if [ ${#1} -le 13 ]; then
        eval "$2=\$((0x$1))"
        return
    fi
    __m_fix_unhalves 0 $((0x${1%????????})) $((0x${1#"${1%????????}"})) "$2"
}
