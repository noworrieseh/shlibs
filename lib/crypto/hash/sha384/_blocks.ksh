# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base dash
shlibs.import m.fix._fix

# See _blocks.dash, whose round constants this uses.  ksh93's arithmetic is exact only below 2^53
# (lib/m/DESIGN.md "ksh93: 53-bit arithmetic"), so every 64-bit word is two 32-bit halves, NAMEh and
# NAMEl (the names _stream.ksh makes local): a sum adds the low halves first and carries their bits
# above 32 into the high half, and a rotation or shift moves bits between the halves.  The generated
# block reads the state from _H0h _H0l .., leaves it there, and also writes each word as one signed
# 64-bit text into _H0.. (__m_fix_unhalves) for the digest.

# __crypto_hash_sha384_r64 X N SHR OH OL   (generation) the high and low halves of X rotated (SHR 0)
# or shifted (SHR 1) right by N (1 to 63; a shift below 32), as expression text
__crypto_hash_sha384_r64() {
    local __gr_h=${1}h __gr_l=${1}l __gr_n=$2 __gr_t
    if [ "$__gr_n" -ge 32 ]; then __gr_t=$__gr_h __gr_h=$__gr_l __gr_l=$__gr_t __gr_n=$((__gr_n - 32)); fi
    __gr_t="&$(( (1 << __gr_n) - 1 )))<<$((32 - __gr_n)))"
    if [ "$3" = 1 ]; then eval "$4=\"(\$__gr_h>>\$__gr_n)\""
    else eval "$4=\"(\$__gr_h>>\$__gr_n|((\$__gr_l\$__gr_t)\""; fi
    eval "$5=\"(\$__gr_l>>\$__gr_n|((\$__gr_h\$__gr_t)\""
}

# __crypto_hash_sha384_sig X N1 N2 N3 SHR3 OH OL   (generation) rotr N1 ^ rotr N2 ^ (rotr or shr) N3
__crypto_hash_sha384_sig() {
    local __gs_1 __gs_2 __gs_3 __gs_4 __gs_5 __gs_6
    __crypto_hash_sha384_r64 "$1" "$2" 0 __gs_1 __gs_2
    __crypto_hash_sha384_r64 "$1" "$3" 0 __gs_3 __gs_4
    __crypto_hash_sha384_r64 "$1" "$4" "$5" __gs_5 __gs_6
    eval "$6=\"(\$__gs_1^\$__gs_3^\$__gs_5)\" $7=\"(\$__gs_2^\$__gs_4^\$__gs_6)\""
}

__crypto_hash_sha384_gen() {
    local __g_i=0 __g_j __g_p __g_n __g_k __g_kh __g_kl __g_s __g_e= __g_w __g_x __g_y __g_z
    local __g_a __g_b __g_c __g_d __g_E __g_f __g_g __g_h __g_1 __g_2 __g_3 __g_4 __g_M=4294967295
    __g_j=0
    for __g_n in a b c d e f g h; do
        __g_e="${__g_e}_${__g_n}h=\$_H${__g_j}h;_${__g_n}l=\$_H${__g_j}l;"
        __g_j=$((__g_j + 1))
    done
    __g_j=0
    while [ $__g_j -lt 16 ]; do
        __g_p=$((8 * __g_j + 1))
        __g_e="${__g_e}_w${__g_j}h=\$(( \${$__g_p}<<24|\${$((__g_p + 1))}<<16|\${$((__g_p + 2))}<<8|\${$((__g_p + 3))} ));"
        __g_e="${__g_e}_w${__g_j}l=\$(( \${$((__g_p + 4))}<<24|\${$((__g_p + 5))}<<16|\${$((__g_p + 6))}<<8|\${$((__g_p + 7))} ));"
        __g_j=$((__g_j + 1))
    done
    for __g_k in $__CRYPTO_HASH_SHA384_K; do
        __m_fix_halves 1 "$__g_k" __g_kh __g_kl
        set -- _a _b _c _d _e _f _g _h
        __g_n=$(((8 - __g_i % 8 + 0) % 8 + 1)); eval "__g_a=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 1) % 8 + 1)); eval "__g_b=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 2) % 8 + 1)); eval "__g_c=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 3) % 8 + 1)); eval "__g_d=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 4) % 8 + 1)); eval "__g_E=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 5) % 8 + 1)); eval "__g_f=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 6) % 8 + 1)); eval "__g_g=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 7) % 8 + 1)); eval "__g_h=\${$__g_n}"
        __g_w=_w$((__g_i % 16))
        __g_s=
        if [ $__g_i -ge 16 ]; then
            # w[i] = s1(w[i-2]) + w[i-7] + s0(w[i-15]) + w[i-16], in place in the ring of 16
            __g_x=_w$(((__g_i + 1) % 16)) __g_y=_w$(((__g_i + 14) % 16)) __g_z=_w$(((__g_i + 9) % 16))
            __crypto_hash_sha384_sig "$__g_x" 1 8 7 1 __g_1 __g_2
            __crypto_hash_sha384_sig "$__g_y" 19 61 6 1 __g_3 __g_4
            __g_s="_tl=\$(( ${__g_w}l+${__g_z}l+$__g_2+$__g_4 ));"
            __g_s="$__g_s${__g_w}h=\$(( (${__g_w}h+${__g_z}h+$__g_1+$__g_3+(_tl>>32))&$__g_M ));${__g_w}l=\$(( _tl&$__g_M ));"
        fi
        # t = h + K[i] + w[i] + Ch(e,f,g) + S1(e);  d += t (the new e);  h = t + Maj(a,b,c) + S0(a) (the new a)
        __crypto_hash_sha384_sig "$__g_E" 14 18 41 0 __g_1 __g_2
        __crypto_hash_sha384_sig "$__g_a" 28 34 39 0 __g_3 __g_4
        __g_s="${__g_s}_tl=\$(( ${__g_h}l+$__g_kl+${__g_w}l+(${__g_g}l^(${__g_E}l&(${__g_f}l^${__g_g}l)))+$__g_2 ));"
        __g_s="${__g_s}_th=\$(( (${__g_h}h+$__g_kh+${__g_w}h+(${__g_g}h^(${__g_E}h&(${__g_f}h^${__g_g}h)))+$__g_1+(_tl>>32))&$__g_M ));_tl=\$(( _tl&$__g_M ));"
        __g_s="${__g_s}_ul=\$(( ${__g_d}l+_tl ));${__g_d}h=\$(( (${__g_d}h+_th+(_ul>>32))&$__g_M ));${__g_d}l=\$(( _ul&$__g_M ));"
        __g_s="${__g_s}_ul=\$(( _tl+(${__g_a}l&${__g_b}l|${__g_c}l&(${__g_a}l|${__g_b}l))+$__g_4 ));"
        __g_s="${__g_s}${__g_h}h=\$(( (_th+(${__g_a}h&${__g_b}h|${__g_c}h&(${__g_a}h|${__g_b}h))+$__g_3+(_ul>>32))&$__g_M ));${__g_h}l=\$(( _ul&$__g_M ));"
        __g_e=$__g_e$__g_s
        __g_i=$((__g_i + 1))
    done
    __g_j=0
    for __g_n in a b c d e f g h; do
        __g_e="${__g_e}_ul=\$(( _H${__g_j}l+_${__g_n}l ));_H${__g_j}h=\$(( (_H${__g_j}h+_${__g_n}h+(_ul>>32))&$__g_M ));"
        __g_e="${__g_e}_H${__g_j}l=\$(( _ul&$__g_M ));__m_fix_unhalves 1 \$_H${__g_j}h \$_H${__g_j}l _H$__g_j;"
        __g_j=$((__g_j + 1))
    done
    __CRYPTO_HASH_SHA384_BLOCK=$__g_e
}
