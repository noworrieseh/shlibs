# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import crypto._expr

# See _blocks.  sh: pure POSIX shell (dash), no native arrays.  The input bytes come from a
# data.array.* proxy through data.bytes.valid (one call, then positional parameters); the padded
# message is edited in that proxy by crypto.hash._stream's final.  As in the other crypto .sh files, one 64-byte
# block is one generated expression over scalars (_w0.._w15, _H0.._H3, the renamed registers), so
# there is no array indexing in the hot loop.  dash has no comma operator in arithmetic, so the
# expression is a string of semicolon-separated assignments, evaluated with one eval per block.
# A 64-round block is about 20 KB.

# Round constants, word indices and rotation counts as space-separated lists (shell has no arrays).
__CRYPTO_HASH_MD5_K='0xd76aa478 0xe8c7b756 0x242070db 0xc1bdceee 0xf57c0faf 0x4787c62a 0xa8304613 0xfd469501 0x698098d8 0x8b44f7af 0xffff5bb1 0x895cd7be 0x6b901122 0xfd987193 0xa679438e 0x49b40821 0xf61e2562 0xc040b340 0x265e5a51 0xe9b6c7aa 0xd62f105d 0x02441453 0xd8a1e681 0xe7d3fbc8 0x21e1cde6 0xc33707d6 0xf4d50d87 0x455a14ed 0xa9e3e905 0xfcefa3f8 0x676f02d9 0x8d2a4c8a 0xfffa3942 0x8771f681 0x6d9d6122 0xfde5380c 0xa4beea44 0x4bdecfa9 0xf6bb4b60 0xbebfbc70 0x289b7ec6 0xeaa127fa 0xd4ef3085 0x04881d05 0xd9d4d039 0xe6db99e5 0x1fa27cf8 0xc4ac5665 0xf4292244 0x432aff97 0xab9423a7 0xfc93a039 0x655b59c3 0x8f0ccc92 0xffeff47d 0x85845dd1 0x6fa87e4f 0xfe2ce6e0 0xa3014314 0x4e0811a1 0xf7537e82 0xbd3af235 0x2ad7d2bb 0xeb86d391'
__CRYPTO_HASH_MD5_G='0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 1 6 11 0 5 10 15 4 9 14 3 8 13 2 7 12 5 8 11 14 1 4 7 10 13 0 3 6 9 12 15 2 0 7 14 5 12 3 10 1 8 15 6 13 4 11 2 9'
__CRYPTO_HASH_MD5_S='7 12 17 22 7 12 17 22 7 12 17 22 7 12 17 22 5 9 14 20 5 9 14 20 5 9 14 20 5 9 14 20 4 11 16 23 4 11 16 23 4 11 16 23 4 11 16 23 6 10 15 21 6 10 15 21 6 10 15 21 6 10 15 21'

__CRYPTO_HASH_MD5_BLOCK=

# __crypto_hash_md5_word LIST N OUTVAR   word N (from 0) of a space-separated list, when the module
# is sourced.  Only the generator calls it, so the cost of set -- does not reach the hot path.
__crypto_hash_md5_word() {
    local __gw_i=$2 __gw_out=$3
    set -- $1
    shift "$__gw_i"
    eval "$__gw_out=\$1"
}

__crypto_hash_md5_gen() {
    local __gi_i __gi_j __gi_p __gi_k __gi_g __gi_s __gi_F __gi_e= __gi_L __gi_r __gi_r0 __gi_r1 __gi_r2 __gi_r3
    # a little-endian word of the bytes ${1} .. ${4} (a crypto._expr template); the block's bytes
    # are the positional parameters of the code that runs it, so a word's operands are ${N} too
    __crypto_expr_load_le32 '${1}' '${2}' '${3}' '${4}' __gi_L
    __gi_e='_a=$((_H0));_b=$((_H1));_c=$((_H2));_d=$((_H3));'
    __gi_j=0
    while [ $__gi_j -lt 16 ]; do
        __gi_p=$((4 * __gi_j + 1))
        set -- "\${$__gi_p}" "\${$((__gi_p + 1))}" "\${$((__gi_p + 2))}" "\${$((__gi_p + 3))}"
        eval "__gi_e=\"\${__gi_e}_w$__gi_j=\\\$(( $__gi_L ));\""
        __gi_j=$((__gi_j + 1))
    done
    __gi_i=0
    while [ $__gi_i -lt 64 ]; do
        __crypto_hash_md5_word "$__CRYPTO_HASH_MD5_K" "$__gi_i" __gi_k
        __crypto_hash_md5_word "$__CRYPTO_HASH_MD5_G" "$__gi_i" __gi_g
        # each quarter rotates by the same four counts in turn: make their fragments at its start
        if [ $((__gi_i % 16)) -lt 4 ]; then
            __crypto_hash_md5_word "$__CRYPTO_HASH_MD5_S" "$__gi_i" __gi_s
            __crypto_expr_rotl32 _t "$__gi_s" __gi_r$((__gi_i % 4))
        fi
        eval "__gi_r=\$__gi_r$((__gi_i % 4))"
        if [ $__gi_i -lt 16 ]; then __gi_F='(_b&_c)|((~_b)&_d)'
        elif [ $__gi_i -lt 32 ]; then __gi_F='(_d&_b)|((~_d)&_c)'
        elif [ $__gi_i -lt 48 ]; then __gi_F='_b^_c^_d'
        else __gi_F='_c^(_b|(~_d))'
        fi
        __gi_e="${__gi_e}_t=\$(( (_a + ($__gi_F) + $__gi_k + _w$__gi_g) & 4294967295 ));"
        __gi_e="${__gi_e}_t=\$(( $__gi_r ));"
        __gi_e="${__gi_e}_a=\$_d;_d=\$_c;_c=\$_b;_b=\$(( (_b + _t) & 4294967295 ));"
        __gi_i=$((__gi_i + 1))
    done
    __gi_e="${__gi_e}_H0=\$(( (_H0 + _a) & 4294967295 ));_H1=\$(( (_H1 + _b) & 4294967295 ));"
    __gi_e="${__gi_e}_H2=\$(( (_H2 + _c) & 4294967295 ));_H3=\$(( (_H3 + _d) & 4294967295 ));"
    __CRYPTO_HASH_MD5_BLOCK=$__gi_e
}
__crypto_hash_md5_gen
