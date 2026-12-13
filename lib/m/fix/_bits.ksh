# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# See _bits.  ksh93 (_fix.ksh): types up to 32 bits are the default's, on _expr.ksh's templates, with
# the popcount below (the default's SWAR sum uses 64-bit masks and a product up to 2^63).  An i64 or
# u64 is split into its two 32-bit halves (__m_fix_halves), worked on half by half with every
# intermediate below 2^53 (a left shift masks off the bits that leave the half first), and joined
# back with __m_fix_unhalves.  shr of an i64 fills the top bits with its sign.
__m_fix_base __m_fix_bit

__m_fix_bit() {
    case $2 in i64|u64) ;; *) __m_fix_bit_base "$@"; return ;; esac
    local __mfb_op=$1 __mfb_s=0 __mfb_x __mfb_y __mfb_n=0 __mfb_r __mfb_o __mfb_h __mfb_l __mfb_h2 __mfb_l2 __mfb_t
    shift
    case $__mfb_op in
        and|or|xor|shl|shr|rotl|rotr) [ $# -ge 3 ] && [ $# -le 4 ] || return 2; __mfb_o=$4 ;;
        *) [ $# -ge 2 ] && [ $# -le 3 ] || return 2; __mfb_o=$3 ;;
    esac
    [ -z "$__mfb_o" ] || shlibs.isvarname "$__mfb_o" || return 2
    __m_dec_clear "$__mfb_o"
    [ "$1" = u64 ] || __mfb_s=1
    __m_fix_in 64 "$__mfb_s" "$2" __mfb_x || return 2
    case $__mfb_op in
        and|or|xor) __m_fix_in 64 "$__mfb_s" "$3" __mfb_y || return 2; __m_fix_halves "$__mfb_s" "$__mfb_y" __mfb_h2 __mfb_l2 ;;
        shl|shr|rotl|rotr) __m_fix_shift 64 "$3" __mfb_n || return 2 ;;
    esac
    __m_fix_halves "$__mfb_s" "$__mfb_x" __mfb_h __mfb_l
    case $__mfb_op in
        and) __mfb_h=$((__mfb_h & __mfb_h2)) __mfb_l=$((__mfb_l & __mfb_l2)) ;;
        or) __mfb_h=$((__mfb_h | __mfb_h2)) __mfb_l=$((__mfb_l | __mfb_l2)) ;;
        xor) __mfb_h=$((__mfb_h ^ __mfb_h2)) __mfb_l=$((__mfb_l ^ __mfb_l2)) ;;
        not) __mfb_h=$((__mfb_h ^ 4294967295)) __mfb_l=$((__mfb_l ^ 4294967295)) ;;
        shl)
            if [ "$__mfb_n" -ge 32 ]; then
                __mfb_h=$(( (__mfb_l & ((1 << (64 - __mfb_n)) - 1)) << (__mfb_n - 32) )) __mfb_l=0
            elif [ "$__mfb_n" -gt 0 ]; then
                __mfb_h=$(( ((__mfb_h & ((1 << (32 - __mfb_n)) - 1)) << __mfb_n) | (__mfb_l >> (32 - __mfb_n)) ))
                __mfb_l=$(( (__mfb_l & ((1 << (32 - __mfb_n)) - 1)) << __mfb_n ))
            fi
            ;;
        shr)
            # logical, then for a negative i64 the top N bits set
            __mfb_t=$(( __mfb_s && __mfb_h >= 2147483648 ))
            if [ "$__mfb_n" -ge 32 ]; then
                __mfb_l=$(( __mfb_h >> (__mfb_n - 32) )) __mfb_h=0
                [ "$__mfb_t" = 0 ] || __mfb_h=4294967295 __mfb_l=$(( __mfb_l | (4294967295 ^ ((1 << (64 - __mfb_n)) - 1)) ))
            elif [ "$__mfb_n" -gt 0 ]; then
                __mfb_l=$(( (__mfb_l >> __mfb_n) | ((__mfb_h & ((1 << __mfb_n) - 1)) << (32 - __mfb_n)) ))
                __mfb_h=$(( __mfb_h >> __mfb_n ))
                [ "$__mfb_t" = 0 ] || __mfb_h=$(( __mfb_h | (4294967295 ^ ((1 << (32 - __mfb_n)) - 1)) ))
            fi
            ;;
        rotl|rotr)
            [ "$__mfb_op" = rotl ] || __mfb_n=$(( (64 - __mfb_n) % 64 ))
            if [ "$__mfb_n" -ge 32 ]; then
                __mfb_t=$__mfb_h __mfb_h=$__mfb_l __mfb_l=$__mfb_t __mfb_n=$((__mfb_n - 32))
            fi
            if [ "$__mfb_n" -gt 0 ]; then
                __mfb_t=$__mfb_h
                __mfb_h=$(( ((__mfb_h & ((1 << (32 - __mfb_n)) - 1)) << __mfb_n) | (__mfb_l >> (32 - __mfb_n)) ))
                __mfb_l=$(( ((__mfb_l & ((1 << (32 - __mfb_n)) - 1)) << __mfb_n) | (__mfb_t >> (32 - __mfb_n)) ))
            fi
            ;;
        popcount)
            __m_fix_popcount "$__mfb_h" __mfb_t
            __m_fix_popcount "$__mfb_l" __mfb_r
            shell.retvar "$__mfb_o" $((__mfb_r + __mfb_t))
            return
            ;;
        clz|ctz)
            # clz: the first half that is not zero, from the top; ctz: from the bottom
            if [ "$__mfb_op" = clz ]; then __mfb_t=$__mfb_h __mfb_y=$__mfb_l; else __mfb_t=$__mfb_l __mfb_y=$__mfb_h; fi
            __mfb_r=0
            if [ "$__mfb_t" -eq 0 ]; then __mfb_t=$__mfb_y __mfb_r=32; fi
            if [ "$__mfb_t" -eq 0 ]; then
                __mfb_r=64
            elif [ "$__mfb_op" = ctz ]; then
                __m_fix_popcount $(( (__mfb_t & (-__mfb_t)) - 1 )) __mfb_y
                __mfb_r=$((__mfb_r + __mfb_y))
            else
                __mfb_r=$((__mfb_r + 31))
                for __mfb_y in 16 8 4 2 1; do
                    if [ $((__mfb_t >> __mfb_y)) -ne 0 ]; then __mfb_t=$((__mfb_t >> __mfb_y)) __mfb_r=$((__mfb_r - __mfb_y)); fi
                done
            fi
            shell.retvar "$__mfb_o" "$__mfb_r"
            return
            ;;
        bswap)
            __mfb_t=$__mfb_h
            __mfb_h=$(( ((__mfb_l & 255) << 24) | (((__mfb_l >> 8) & 255) << 16) | (((__mfb_l >> 16) & 255) << 8) | (__mfb_l >> 24) ))
            __mfb_l=$(( ((__mfb_t & 255) << 24) | (((__mfb_t >> 8) & 255) << 16) | (((__mfb_t >> 16) & 255) << 8) | (__mfb_t >> 24) ))
            ;;
        *) return 2 ;;
    esac
    __m_fix_unhalves "$__mfb_s" "$__mfb_h" "$__mfb_l" __mfb_r
    shell.retvar "$__mfb_o" "$__mfb_r"
}

# __m_fix_popcount P OUT   the number of 1 bits in P, 0 to 2^32 - 1 (a pattern of 32 bits or fewer)
__m_fix_popcount() {
    local __mfc_c=$1
    __mfc_c=$(( __mfc_c - ((__mfc_c >> 1) & 1431655765) ))
    __mfc_c=$(( (__mfc_c & 858993459) + ((__mfc_c >> 2) & 858993459) ))
    __mfc_c=$(( (__mfc_c + (__mfc_c >> 4)) & 252645135 ))
    eval "$2=\$(( (__mfc_c + (__mfc_c >> 8) + (__mfc_c >> 16) + (__mfc_c >> 24)) & 63 ))"
}
