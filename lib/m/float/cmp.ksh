# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base
shlibs.import m.fix._fix

# See cmp.  ksh93's arithmetic is exact only below 2^53 (lib/m/fix/_fix.ksh), and an f64 key needs 64
# bits: for f64 the key is text instead, p and the 16 hex digits of the magnitude for a positive value
# (and both zeros), n and those of the magnitude's complement for a negative one, so that keys compare
# as strings in the order of the values.  f16, bf16 and f32 are the default's.
__m_fix_base __m_float_cmp

__m_float_cmp() {
    [ "$1" = f64 ] || { __m_float_cmp_base "$@"; return; }
    [ $# -ge 3 ] && [ $# -le 4 ] || return 2
    [ -z "$4" ] || shlibs.isvarname "$4" || return 2
    __m_dec_clear "$4"
    local __mfq_c __mfq_s __mfq_m __mfq_e __mfq_f __mfq_h __mfq_a __mfq_b __mfq_r
    __m_flt_in f64 "$2" __mfq_c __mfq_s __mfq_m __mfq_e __mfq_f || return 2
    [ "$__mfq_c" != q ] || __mfq_r=q
    __m_flt_pack f64 "$__mfq_c" "$__mfq_s" "$__mfq_m" "$__mfq_e" __mfq_h
    __m_float_key64 "$__mfq_h" __mfq_a
    __m_flt_in f64 "$3" __mfq_c __mfq_s __mfq_m __mfq_e __mfq_f || return 2
    [ "$__mfq_c" != q ] || __mfq_r=q
    [ -z "$__mfq_r" ] || return 1
    __m_flt_pack f64 "$__mfq_c" "$__mfq_s" "$__mfq_m" "$__mfq_e" __mfq_h
    __m_float_key64 "$__mfq_h" __mfq_b
    if [[ $__mfq_a < $__mfq_b ]]; then __mfq_r=-1; elif [[ $__mfq_a > $__mfq_b ]]; then __mfq_r=1; else __mfq_r=0; fi
    shell.retvar "$4" "$__mfq_r"
}

# __m_float_key64 HEX OUT   the key of 16 hex digits of f64 bits
__m_float_key64() {
    local __mfy_h=$((0x${1%????????})) __mfy_l=$((0x${1#????????}))
    if [ "$__mfy_h" -lt 2147483648 ] || [ "$__mfy_h$__mfy_l" = 21474836480 ]; then
        shlibs.printf "$2" 'p%08x%08x' $((__mfy_h & 2147483647)) "$__mfy_l"
    else
        shlibs.printf "$2" 'n%08x%08x' $((4294967295 - __mfy_h)) $((4294967295 - __mfy_l))
    fi
}
