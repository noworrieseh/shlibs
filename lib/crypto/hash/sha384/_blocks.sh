# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import crypto._expr

# See _blocks.  sh: pure POSIX shell (dash), no native arrays.  The input bytes come from a
# data.array.* proxy through data.bytes.valid (one call, then positional parameters $1..$128); the
# padded message is edited in a proxy by crypto.hash._stream's final.  As in the other crypto .sh
# files, one 128-byte block is one generated text of POSIX assignments over scalars (_w0.._w15,
# _H0.._H7, the renamed registers), evaluated with one eval per block: dash has no comma operator in
# arithmetic.  Words are 64-bit integers (dash arithmetic is 64-bit), every right shift masked.
# A block is about 36 KB.

# Round constants K[0..79] as signed 64-bit decimals (see _blocks), a space-separated list.
__CRYPTO_HASH_SHA384_K='4794697086780616226 8158064640168781261 -5349999486874862801 -1606136188198331460
4131703408338449720 6480981068601479193 -7908458776815382629 -6116909921290321640
-2880145864133508542 1334009975649890238 2608012711638119052 6128411473006802146
8268148722764581231 -9160688886553864527 -7215885187991268811 -4495734319001033068
-1973867731355612462 -1171420211273849373 1135362057144423861 2597628984639134821
3308224258029322869 5365058923640841347 6679025012923562964 8573033837759648693
-7476448914759557205 -6327057829258317296 -5763719355590565569 -4658551843659510044
-4116276920077217854 -3051310485924567259 489312712824947311 1452737877330783856
2861767655752347644 3322285676063803686 5560940570517711597 5996557281743188959
7280758554555802590 8532644243296465576 -9096487096722542874 -7894198246740708037
-6719396339535248540 -6333637450476146687 -4446306890439682159 -4076793802049405392
-3345356375505022440 -2983346525034927856 -860691631967231958 1182934255886127544
1847814050463011016 2177327727835720531 2830643537854262169 3796741975233480872
4115178125766777443 5681478168544905931 6601373596472566643 7507060721942968483
8399075790359081724 8693463985226723168 -8878714635349349518 -8302665154208450068
-8016688836872298968 -6606660893046293015 -4685533653050689259 -4147400797238176981
-3880063495543823972 -3348786107499101689 -1523767162380948706 -757361751448694408
500013540394364858 748580250866718886 1242879168328830382 1977374033974150939
2944078676154940804 3659926193048069267 4368137639120453308 4836135668995329356
5532061633213252278 6448918945643986474 6902733635092675308 7801388544844847127'

__CRYPTO_HASH_SHA384_BLOCK=

# Generated on first use by __crypto_hash_sha384_gen.  The eight names are the registers a..h; at
# round i register r lives in name (r - i) mod 8, so a round overwrites only the names of the new e
# (register 4) and the new a (register 0), and after 80 rounds the names are back where they
# started.  For i >= 16 the schedule overwrites _w(i%16) in place; the other words it reads are at
# (i+1)%16 (w[i-15]), (i+14)%16 (w[i-2]) and (i+9)%16 (w[i-7]).
__crypto_hash_sha384_gen() {
    local __g_i=0 __g_j __g_p __g_n __g_k __g_s __g_e= __g_w __g_x __g_y __g_z
    local __g_a __g_b __g_c __g_d __g_f __g_g __g_h __g_en __g_an __g_r1 __g_r2 __g_r3
    local __g_s0 __g_s1 __g_S0 __g_S1 __g_L __g_E

    # Templates (crypto._expr): the sigmas s0 of ${1} and s1 of ${2} (the schedule), S1 of ${1} and
    # S0 of ${2} (the round), and a big-endian word of the bytes ${1} .. ${8} (the block's bytes are
    # the positional parameters of the code that runs it, so a word's operands are ${N} too).
    __crypto_expr_rotr64 '${1}' 1 __g_r1; __crypto_expr_rotr64 '${1}' 8 __g_r2; __crypto_expr_shr64 '${1}' 7 __g_r3
    __g_s0="($__g_r1^$__g_r2^$__g_r3)"
    __crypto_expr_rotr64 '${2}' 19 __g_r1; __crypto_expr_rotr64 '${2}' 61 __g_r2; __crypto_expr_shr64 '${2}' 6 __g_r3
    __g_s1="($__g_r1^$__g_r2^$__g_r3)"
    __crypto_expr_rotr64 '${1}' 14 __g_r1; __crypto_expr_rotr64 '${1}' 18 __g_r2; __crypto_expr_rotr64 '${1}' 41 __g_r3
    __g_S1="($__g_r1^$__g_r2^$__g_r3)"
    __crypto_expr_rotr64 '${2}' 28 __g_r1; __crypto_expr_rotr64 '${2}' 34 __g_r2; __crypto_expr_rotr64 '${2}' 39 __g_r3
    __g_S0="($__g_r1^$__g_r2^$__g_r3)"
    __crypto_expr_load_be64 '${1}' '${2}' '${3}' '${4}' '${5}' '${6}' '${7}' '${8}' __g_L

    __g_e='_a=$_H0;_b=$_H1;_c=$_H2;_d=$_H3;_e=$_H4;_f=$_H5;_g=$_H6;_h=$_H7;'
    __g_j=0
    while [ $__g_j -lt 16 ]; do
        __g_p=$((8 * __g_j + 1))
        set -- "\${$__g_p}" "\${$((__g_p + 1))}" "\${$((__g_p + 2))}" "\${$((__g_p + 3))}" \
          "\${$((__g_p + 4))}" "\${$((__g_p + 5))}" "\${$((__g_p + 6))}" "\${$((__g_p + 7))}"
        eval "__g_e=\"\${__g_e}_w$__g_j=\\\$(( $__g_L ));\""
        __g_j=$((__g_j + 1))
    done

    for __g_k in $__CRYPTO_HASH_SHA384_K; do
        set -- _a _b _c _d _e _f _g _h
        __g_n=$(((8 - __g_i % 8 + 0) % 8 + 1)); eval "__g_a=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 1) % 8 + 1)); eval "__g_b=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 2) % 8 + 1)); eval "__g_c=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 3) % 8 + 1)); eval "__g_d=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 4) % 8 + 1)); eval "__g_E=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 5) % 8 + 1)); eval "__g_f=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 6) % 8 + 1)); eval "__g_g=\${$__g_n}"
        __g_n=$(((8 - __g_i % 8 + 7) % 8 + 1)); eval "__g_h=\${$__g_n}"
        __g_en=$__g_d __g_an=$__g_h
        __g_w=_w$((__g_i % 16))
        __g_s=
        if [ $__g_i -ge 16 ]; then
            # w[i] = s1(w[i-2]) + w[i-7] + s0(w[i-15]) + w[i-16], in place in the ring of 16
            __g_x=_w$(((__g_i + 1) % 16))
            __g_y=_w$(((__g_i + 14) % 16))
            __g_z=_w$(((__g_i + 9) % 16))
            set -- $__g_x $__g_y
            eval "__g_s=\"$__g_w=\\\$(( $__g_w + $__g_z + $__g_s0 + $__g_s1 ));\""
        fi
        set -- $__g_E $__g_a
        eval "__g_r1=\"$__g_S1\" __g_r2=\"$__g_S0\""
        # t = h + K[i] + w[i] + Ch(e,f,g) + S1(e);  d += t (the new e);  h = t + Maj(a,b,c) + S0(a) (the new a)
        __g_s="${__g_s}_t=\$(( ${__g_h}+${__g_k}+${__g_w}+(${__g_g}^(${__g_E}&(${__g_f}^${__g_g})))+$__g_r1 ));"
        __g_s="$__g_s$__g_en=\$(( $__g_en+_t ));"
        __g_s="$__g_s$__g_an=\$(( _t+($__g_a&$__g_b|$__g_c&($__g_a|$__g_b))+$__g_r2 ));"
        __g_e=$__g_e$__g_s
        __g_i=$((__g_i + 1))
    done
    __CRYPTO_HASH_SHA384_BLOCK="${__g_e}_H0=\$((_H0+_a));_H1=\$((_H1+_b));_H2=\$((_H2+_c));_H3=\$((_H3+_d));_H4=\$((_H4+_e));_H5=\$((_H5+_f));_H6=\$((_H6+_g));_H7=\$((_H7+_h));"
}
