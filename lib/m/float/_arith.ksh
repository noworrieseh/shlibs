# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# See _arith.  ksh93's arithmetic is exact only below 2^53 (lib/m/fix/_fix.ksh): the four cores are the
# default's for f16, bf16 and f32, whose values stay below that, and exact with m._nat for f64, handing
# __m_flt_round its result as decimal text (_flt.ksh rounds that): add is A * 2^d +- B (when d, the
# exponent difference, is over 60, B only makes a sticky bit below three guard bits, as in the
# default), mul the whole product, div floor(MA * 2^(P+3) / MB) and sqrt floor(sqrt(M * 4^K)), each
# with a non-zero remainder jammed into the lowest bit.
__m_fix_base __m_flt_addm
__m_fix_base __m_flt_mulm
__m_fix_base __m_flt_divm
__m_fix_base __m_flt_sqrtm

__m_flt_addm() {
    if [ ${#2} -le 8 ] && [ ${#5} -le 8 ]; then __m_flt_addm_base "$@"; return; fi
    local __mfak_sa=$1 __mfak_ma=$2 __mfak_ea=$3 __mfak_sb=$4 __mfak_mb=$5 __mfak_eb=$6 __mfak_t __mfak_m __mfak_s
    if [ "$__mfak_ea" -lt "$__mfak_eb" ]; then
        __mfak_t=$__mfak_ma __mfak_ma=$__mfak_mb __mfak_mb=$__mfak_t
        __mfak_t=$__mfak_ea __mfak_ea=$__mfak_eb __mfak_eb=$__mfak_t
        __mfak_t=$__mfak_sa __mfak_sa=$__mfak_sb __mfak_sb=$__mfak_t
    fi
    __mfak_t=$((__mfak_ea - __mfak_eb))
    if [ "$__mfak_t" -gt 60 ]; then
        __m_nat_mulsmall "$__mfak_ma" 8 __mfak_ma
        __mfak_mb=1 __mfak_eb=$((__mfak_ea - 3))
    else
        __m_nat_pow 2 "$__mfak_t" __mfak_t
        __m_nat_mul "$__mfak_ma" "$__mfak_t" __mfak_ma
    fi
    __mfak_s=$__mfak_sa
    if [ "$__mfak_sa" = "$__mfak_sb" ]; then
        __m_nat_add "$__mfak_ma" "$__mfak_mb" __mfak_m
    else
        __m_nat_cmp "$__mfak_ma" "$__mfak_mb" __mfak_t
        case $__mfak_t in
            1) __m_nat_sub "$__mfak_ma" "$__mfak_mb" __mfak_m ;;
            0) __mfak_m=0 __mfak_s=0 ;;
            *) __m_nat_sub "$__mfak_mb" "$__mfak_ma" __mfak_m; __mfak_s=$__mfak_sb ;;
        esac
    fi
    eval "$7=\$__mfak_s $8=\$__mfak_m $9=\$__mfak_eb"
}

__m_flt_mulm() {
    __m_nat_mul "$1" "$2" "$3"
    eval "$4=0"
}

__m_flt_divm() {
    [ "$3" -gt 24 ] || { __m_flt_divm_base "$@"; return; }
    local __mfak_n __mfak_q __mfak_r
    __m_nat_pow 2 $(($3 + 3)) __mfak_n
    __m_nat_mul "$1" "$__mfak_n" __mfak_n
    __m_nat_divmod "$__mfak_n" "$2" __mfak_q __mfak_r
    __m_flt_jam "$__mfak_q" "$__mfak_r" "$4"
}

__m_flt_sqrtm() {
    [ ${#1} -gt 9 ] || { __m_flt_sqrtm_base "$@"; return; }
    local __mfak_n __mfak_q __mfak_r
    __m_nat_pow 4 "$2" __mfak_n
    __m_nat_mul "$1" "$__mfak_n" __mfak_n
    __m_nat_isqrt "$__mfak_n" __mfak_q
    __m_nat_mul "$__mfak_q" "$__mfak_q" __mfak_r
    [ "$__mfak_r" = "$__mfak_n" ] && __mfak_r=0 || __mfak_r=1
    __m_flt_jam "$__mfak_q" "$__mfak_r" "$3"
}

# __m_flt_jam Q R OUT   Q with its lowest bit set when the remainder R is not 0 (Q | (R != 0))
__m_flt_jam() {
    case $2:$1 in
        0:*|*:*[13579]) eval "$3=\$1" ;;
        *) __m_nat_add "$1" 1 "$3" ;;
    esac
}
