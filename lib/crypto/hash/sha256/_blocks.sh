# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import crypto._expr

# See _blocks.  sh: pure POSIX shell (dash), no native arrays.  The input bytes come
# from a data.array.* proxy through data.bytes.valid (one call, then positional parameters); the padded
# message is edited in that proxy by crypto.hash.md_pad.  As in sha256.zsh, one 64-byte block is one
# generated expression over scalars (_w0.._w15, _H0.._H7, the renamed registers), so there is no array
# indexing in the hot loop.  dash has no comma operator in arithmetic, so the expression is a string of
# semicolon-separated assignments, evaluated with one eval per block.  A 64-round block is about 32 KB.

# Round constants, as arithmetic literals (a space-separated list: shell has no arrays here).
__CRYPTO_HASH_SHA256_K='0x428a2f98 0x71374491 0xb5c0fbcf 0xe9b5dba5 0x3956c25b 0x59f111f1 0x923f82a4 0xab1c5ed5 0xd807aa98 0x12835b01 0x243185be 0x550c7dc3 0x72be5d74 0x80deb1fe 0x9bdc06a7 0xc19bf174 0xe49b69c1 0xefbe4786 0x0fc19dc6 0x240ca1cc 0x2de92c6f 0x4a7484aa 0x5cb0a9dc 0x76f988da 0x983e5152 0xa831c66d 0xb00327c8 0xbf597fc7 0xc6e00bf3 0xd5a79147 0x06ca6351 0x14292967 0x27b70a85 0x2e1b2138 0x4d2c6dfc 0x53380d13 0x650a7354 0x766a0abb 0x81c2c92e 0x92722c85 0xa2bfe8a1 0xa81a664b 0xc24b8b70 0xc76c51a3 0xd192e819 0xd6990624 0xf40e3585 0x106aa070 0x19a4c116 0x1e376c08 0x2748774c 0x34b0bcb5 0x391c0cb3 0x4ed8aa4a 0x5b9cca4f 0x682e6ff3 0x748f82ee 0x78a5636f 0x84c87814 0x8cc70208 0x90befffa 0xa4506ceb 0xbef9a3f7 0xc67178f2'

__CRYPTO_HASH_SHA256_BLOCK=

# Generated once, when this file is sourced, by __crypto_hash_sha256_gen (named _init before
# crypto.hash.sha256.init existed, whose function name it would have taken).  Words are masked to 32 bits and rotated by doubling
# them (X = x | x<<32): rotr(x,n) is then the low 32 bits of X>>n, so a sigma's three rotations share
# one mask.  Round i uses the register names of the rotating a..h mapping, so the SHA moves are just
# names in the generated text.  For i >= 16 the schedule overwrites _w(i%16) in place; the other words
# it reads are at (i+1)%16 (w[i-15]), (i+14)%16 (w[i-2]) and (i+9)%16 (w[i-7]).
__crypto_hash_sha256_gen() {
    local __si_i __si_j __si_k __si_e= __si_W __si_X __si_Y __si_Z
    local __si_A __si_B __si_C __si_D __si_E __si_F __si_G __si_H __si_p __si_L __si_D1 __si_D2
    local __si_s0 __si_s1 __si_S0 __si_S1 __si_d1 __si_d2

    # crypto._expr: the rotations of the sigmas, on the doubled words _X and _Y; templates: ${1} and
    # ${2} doubled, and a big-endian word of the bytes ${1} .. ${4} (the block's bytes are the
    # positional parameters of the code that runs it, so a word's operands are ${N} too)
    __crypto_expr_rotr32x2 _X 7 18 __si_s0; __crypto_expr_rotr32x2 _Y 17 19 __si_s1
    __crypto_expr_rotr32x3 _X 6 11 25 __si_S1; __crypto_expr_rotr32x3 _X 2 13 22 __si_S0
    __crypto_expr_dup32 '${1}' __si_D1; __crypto_expr_dup32 '${2}' __si_D2
    __crypto_expr_load_be32 '${1}' '${2}' '${3}' '${4}' __si_L
    __si_e="${__si_e}_a=\$((_H0));_b=\$((_H1));_c=\$((_H2));_d=\$((_H3));"
    __si_e="${__si_e}_e=\$((_H4));_f=\$((_H5));_g=\$((_H6));_h=\$((_H7));"
    __si_j=0
    while [ $__si_j -lt 16 ]; do
        __si_p=$((4 * __si_j + 1))
        set -- "\${$__si_p}" "\${$((__si_p + 1))}" "\${$((__si_p + 2))}" "\${$((__si_p + 3))}"
        eval "__si_e=\"\${__si_e}_w$__si_j=\\\$(( $__si_L ));\""
        __si_j=$((__si_j + 1))
    done

    __si_i=0
    for __si_k in $__CRYPTO_HASH_SHA256_K; do
        case $((__si_i % 8)) in
            0) __si_A=_a; __si_B=_b; __si_C=_c; __si_D=_d; __si_E=_e; __si_F=_f; __si_G=_g; __si_H=_h ;;
            1) __si_A=_h; __si_B=_a; __si_C=_b; __si_D=_c; __si_E=_d; __si_F=_e; __si_G=_f; __si_H=_g ;;
            2) __si_A=_g; __si_B=_h; __si_C=_a; __si_D=_b; __si_E=_c; __si_F=_d; __si_G=_e; __si_H=_f ;;
            3) __si_A=_f; __si_B=_g; __si_C=_h; __si_D=_a; __si_E=_b; __si_F=_c; __si_G=_d; __si_H=_e ;;
            4) __si_A=_e; __si_B=_f; __si_C=_g; __si_D=_h; __si_E=_a; __si_F=_b; __si_G=_c; __si_H=_d ;;
            5) __si_A=_d; __si_B=_e; __si_C=_f; __si_D=_g; __si_E=_h; __si_F=_a; __si_G=_b; __si_H=_c ;;
            6) __si_A=_c; __si_B=_d; __si_C=_e; __si_D=_f; __si_E=_g; __si_F=_h; __si_G=_a; __si_H=_b ;;
            7) __si_A=_b; __si_B=_c; __si_C=_d; __si_D=_e; __si_E=_f; __si_F=_g; __si_G=_h; __si_H=_a ;;
        esac
        if [ $__si_i -ge 16 ]; then
            __si_W=_w$((__si_i % 16))
            __si_X=_w$(((__si_i + 1) % 16))
            __si_Y=_w$(((__si_i + 14) % 16))
            __si_Z=_w$(((__si_i + 9) % 16))
            set -- $__si_X $__si_Y
            eval "__si_d1=\"$__si_D1\" __si_d2=\"$__si_D2\""
            __si_e="${__si_e}_X=\$(( $__si_d1 ));_Y=\$(( $__si_d2 ));"
            __si_e="${__si_e}$__si_W=\$(( ($__si_W + $__si_Z + ($__si_s0^($__si_X>>3)) + ($__si_s1^($__si_Y>>10))) & 4294967295 ));"
        else
            __si_W=_w$__si_i
        fi
        # t = h + S1(e) + Ch(e,f,g) + K[i] + w[i];  d += t;  h = t + S0(a) + Maj(a,b,c)
        set -- $__si_E $__si_A
        eval "__si_d1=\"$__si_D1\" __si_d2=\"$__si_D2\""
        __si_e="${__si_e}_X=\$(( $__si_d1 ));"
        __si_e="${__si_e}_t=\$(( $__si_H + $__si_k + $__si_W + ($__si_G^$__si_E&($__si_F^$__si_G)) + $__si_S1 ));"
        __si_e="${__si_e}$__si_D=\$(( ($__si_D + _t) & 4294967295 ));"
        __si_e="${__si_e}_X=\$(( $__si_d2 ));"
        __si_e="${__si_e}$__si_H=\$(( (_t + ($__si_A&$__si_B|$__si_C&($__si_A|$__si_B)) + $__si_S0) & 4294967295 ));"
        __si_i=$((__si_i + 1))
    done
    __si_e="${__si_e}_H0=\$(( (_H0 + _a) & 4294967295 ));_H1=\$(( (_H1 + _b) & 4294967295 ));"
    __si_e="${__si_e}_H2=\$(( (_H2 + _c) & 4294967295 ));_H3=\$(( (_H3 + _d) & 4294967295 ));"
    __si_e="${__si_e}_H4=\$(( (_H4 + _e) & 4294967295 ));_H5=\$(( (_H5 + _f) & 4294967295 ));"
    __si_e="${__si_e}_H6=\$(( (_H6 + _g) & 4294967295 ));_H7=\$(( (_H7 + _h) & 4294967295 ));"
    __CRYPTO_HASH_SHA256_BLOCK=$__si_e
}
__crypto_hash_sha256_gen
