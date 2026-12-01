
# See _blocks.  sh: pure POSIX shell (dash), no native arrays.  The input bytes come from a
# data.array.* proxy through data.bytes.valid (one call, then positional parameters); the padded
# message is edited in that proxy by crypto.hash.md_pad.  As in the other crypto .sh files, one 64-byte
# block is one generated expression over scalars (_w0.._w15, _H0.._H4, the renamed registers), so
# there is no array indexing in the hot loop.  dash has no comma operator in arithmetic, so the
# expression is a string of semicolon-separated assignments, evaluated with one eval per block.
# An 80-round block is about 16 KB.

__CRYPTO_HASH_SHA1_BLOCK=

# Generated once, when this file is sourced, by __crypto_hash_sha1_gen.  Each round renames the five
# registers a..e instead of moving them: round i reads a, b, c, d, e from the names at (0-i), (1-i),
# (2-i), (3-i) and (4-i) mod 5 of the list _a _b _c _d _e, writes the new "a" over the name that held
# "e" (which the round no longer needs) and rotates "b" in place (the new "c").  80 is a multiple of
# 5, so after the last round the names are back where they started.  For i >= 16 the schedule
# overwrites _w(i%16) in place; the other words it reads are at (i+13)%16 (w[i-3]), (i+8)%16 (w[i-8])
# and (i+2)%16 (w[i-14]); w[i-16] is the word being overwritten.
__crypto_hash_sha1_gen() {
    local __si_i __si_j __si_e= __si_k __si_f __si_W __si_X __si_Y __si_Z
    local __si_A __si_B __si_C __si_D __si_E __si_p1 __si_p2 __si_p3 __si_p4

    __si_e="${__si_e}_a=\$((_H0));_b=\$((_H1));_c=\$((_H2));_d=\$((_H3));_e=\$((_H4));"
    __si_j=0
    while [ $__si_j -lt 16 ]; do
        __si_p1=$((4 * __si_j + 1))
        __si_p2=$((__si_p1 + 1))
        __si_p3=$((__si_p1 + 2))
        __si_p4=$((__si_p1 + 3))
        __si_e="${__si_e}_w$__si_j=\$(( \${$__si_p1}<<24 | \${$__si_p2}<<16 | \${$__si_p3}<<8 | \${$__si_p4} ));"
        __si_j=$((__si_j + 1))
    done

    __si_i=0
    while [ $__si_i -lt 80 ]; do
        case $((__si_i % 5)) in
            0) __si_A=_a; __si_B=_b; __si_C=_c; __si_D=_d; __si_E=_e ;;
            1) __si_A=_e; __si_B=_a; __si_C=_b; __si_D=_c; __si_E=_d ;;
            2) __si_A=_d; __si_B=_e; __si_C=_a; __si_D=_b; __si_E=_c ;;
            3) __si_A=_c; __si_B=_d; __si_C=_e; __si_D=_a; __si_E=_b ;;
            4) __si_A=_b; __si_B=_c; __si_C=_d; __si_D=_e; __si_E=_a ;;
        esac
        if [ $__si_i -ge 16 ]; then
            __si_W=_w$((__si_i % 16))
            __si_X=_w$(((__si_i + 13) % 16))
            __si_Y=_w$(((__si_i + 8) % 16))
            __si_Z=_w$(((__si_i + 2) % 16))
            __si_e="${__si_e}_x=\$(($__si_X^$__si_Y^$__si_Z^$__si_W));"
            __si_e="${__si_e}$__si_W=\$(( ((_x<<1)|(_x>>31)) & 4294967295 ));"
        else
            __si_W=_w$__si_i
        fi
        if [ $__si_i -lt 20 ]; then
            __si_f="($__si_D^$__si_B&($__si_C^$__si_D))"; __si_k=0x5a827999
        elif [ $__si_i -lt 40 ]; then
            __si_f="($__si_B^$__si_C^$__si_D)"; __si_k=0x6ed9eba1
        elif [ $__si_i -lt 60 ]; then
            __si_f="($__si_B&$__si_C|$__si_D&($__si_B|$__si_C))"; __si_k=0x8f1bbcdc
        else
            __si_f="($__si_B^$__si_C^$__si_D)"; __si_k=0xca62c1d6
        fi
        # e' = rotl5(a) + f(b,c,d) + e + K + w[i], in the name of e (the new "a");  b = rotl30(b)
        __si_e="${__si_e}$__si_E=\$(( ((($__si_A<<5)|($__si_A>>27)) + $__si_f + $__si_E + $__si_k + $__si_W) & 4294967295 ));"
        __si_e="${__si_e}$__si_B=\$(( (($__si_B<<30)|($__si_B>>2)) & 4294967295 ));"
        __si_i=$((__si_i + 1))
    done
    __si_e="${__si_e}_H0=\$(( (_H0 + _a) & 4294967295 ));_H1=\$(( (_H1 + _b) & 4294967295 ));"
    __si_e="${__si_e}_H2=\$(( (_H2 + _c) & 4294967295 ));_H3=\$(( (_H3 + _d) & 4294967295 ));"
    __si_e="${__si_e}_H4=\$(( (_H4 + _e) & 4294967295 ));"
    __CRYPTO_HASH_SHA1_BLOCK=$__si_e
}
__crypto_hash_sha1_gen
