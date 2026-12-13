# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base
shlibs.import m.fix._arith

# See random.  ksh93's arithmetic is exact only below 2^53 (lib/m/DESIGN.md "ksh93: 53-bit arithmetic"):
# bounds of at most 15 digits and a span below 2^45 (three draws) are the default's; otherwise the span,
# the draws joined 15 bits at a time, the rejection limit and the result are worked out exactly as
# decimal text (m._nat, and m.fix's __m_fix_sadd and __m_fix_scmp for the signs).
__m_fix_base __rand_random_pick

__rand_random_pick() {
    if [ ${#__rand_random_lo} -le 16 ] && [ ${#__rand_random_hi} -le 16 ] &&
        [ $(( __rand_random_hi - __rand_random_lo )) -lt 35184372088832 ]; then
        __rand_random_pick_base
        return
    fi
    case $__rand_random_lo in -*) __rand_random_d=${__rand_random_lo#-} ;; 0) __rand_random_d=0 ;; *) __rand_random_d=-$__rand_random_lo ;; esac
    __m_fix_sadd "$__rand_random_hi" "$__rand_random_d" __rand_random_span
    case $__rand_random_span in -*) return 1 ;; esac
    __m_nat_cmp "$__rand_random_span" 1152921504606846976 __rand_random_k
    [ "$__rand_random_k" -lt 0 ] || return 1
    __m_nat_add "$__rand_random_span" 1 __rand_random_span
    # k draws give 15k bits: the fewest that cover the span + 1 values (now in __rand_random_span)
    __rand_random_k=1 __rand_random_range=32768
    while __m_nat_cmp "$__rand_random_span" "$__rand_random_range" __rand_random_i; [ "$__rand_random_i" -gt 0 ]; do
        __rand_random_k=$((__rand_random_k + 1))
        __m_nat_mulsmall "$__rand_random_range" 32768 __rand_random_range
    done
    __m_nat_divmod "$__rand_random_range" "$__rand_random_span" __rand_random_i __rand_random_lim
    __m_nat_sub "$__rand_random_range" "$__rand_random_lim" __rand_random_lim
    while :; do
        __rand_random_r=0 __rand_random_i=0
        while [ "$__rand_random_i" -lt "$__rand_random_k" ]; do
            rand.rand __rand_random_d
            __m_nat_mulsmall "$__rand_random_r" 32768 __rand_random_r
            __m_nat_add "$__rand_random_r" "$__rand_random_d" __rand_random_r
            __rand_random_i=$((__rand_random_i + 1))
        done
        __m_nat_cmp "$__rand_random_r" "$__rand_random_lim" __rand_random_i
        [ "$__rand_random_i" -lt 0 ] && break
    done
    __m_nat_divmod "$__rand_random_r" "$__rand_random_span" __rand_random_i __rand_random_r
    __m_fix_sadd "$__rand_random_lo" "$__rand_random_r" __rand_random_r
}
