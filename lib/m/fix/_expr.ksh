# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# See _expr.  ksh93's arithmetic is exact only below 2^53 (_fix.ksh), so a template must never hold a
# larger value at any step.  The default's templates do that for 8 and 16 bits, and for 32 bits except
# where a 32-bit value is multiplied or shifted left: there the operand is cut first, so the product or
# the shift stays below 2^49 (mul_wrap: the low 16 bits of A times C, plus the low 16 bits of A's high
# half times C's low half, shifted 16; shl and rotl/rotr: the bits that survive are masked off before
# the shift).  A 64-bit value has no exact expression in ksh93: status 2 for i64 and u64.
__m_fix_base __m_fix_template

__m_fix_template() {
    case $2 in
        64) return 2 ;;
        32) ;;
        *) __m_fix_template_base "$@"; return ;;
    esac
    local __mft_a="($4)" __mft_c="($5)" __mft_t __mft_k __mft_p
    case $1 in
        mul_wrap)
            __mft_t="(($__mft_a & 65535) * ($__mft_c & 4294967295)) + ((((($__mft_a >> 16) & 65535) * ($__mft_c & 65535)) & 65535) << 16)"
            ;;
        shl)
            case $5 in
                [0123456789]|[123456789][0123456789]) __mft_t="($__mft_a & $(((1 << (32 - $5)) - 1))) << $5" ;;
                *) __mft_t="($__mft_a & ((1 << (32 - $__mft_c)) - 1)) << $__mft_c" ;;
            esac
            ;;
        rotl|rotr)
            case $5 in
                [0123456789]|[123456789][0123456789])
                    if [ "$1" = rotl ]; then __mft_k=$(($5 % 32)); else __mft_k=$(((32 - $5) % 32)); fi
                    [ "$__mft_k" -ne 0 ] || { __m_fix_template_base "$@"; return; }
                    __mft_t="(($__mft_a & $(((1 << (32 - __mft_k)) - 1))) << $__mft_k) | (($__mft_a & 4294967295) >> $((32 - __mft_k)))"
                    ;;
                *)
                    if [ "$1" = rotl ]; then __mft_k=$__mft_c; else __mft_k="((32 - $__mft_c) % 32)"; fi
                    __mft_p="($__mft_a & 4294967295)"
                    __mft_t="$__mft_k ? ((($__mft_p & ((1 << (32 - $__mft_k)) - 1)) << $__mft_k) | ($__mft_p >> (32 - $__mft_k))) : $__mft_p"
                    ;;
            esac
            # already below 2^32: only a signed type needs its sign
            if [ "$3" = 0 ]; then __mft_t="($__mft_t)"; else __mft_t="((($__mft_t) ^ 2147483648) - 2147483648)"; fi
            eval "$6=\$__mft_t"
            return 0
            ;;
        *) __m_fix_template_base "$@"; return ;;
    esac
    if [ "$3" = 0 ]; then __mft_t="(($__mft_t) & 4294967295)"
    else __mft_t="(((($__mft_t) & 4294967295) ^ 2147483648) - 2147483648)"; fi
    eval "$6=\$__mft_t"
}
