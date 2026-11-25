shlibs.import data.array.isarray

# crypto.aead.gcmseal KEY IV AAD PT OUT TAG   AES-128-GCM encryption
#
# sh (dash) implementation: pure POSIX shell, no native arrays, no $'...', no printf -v, no comma
# operator in arithmetic.  Byte arrays are data.array.* proxies, read once through data.bytes.valid
# into a space-separated list and then through the positional parameters.  All working state lives in
# scalars (__GC_*); expressions are built once in __crypto_aead_gcm_init and run with one eval per
# GHASH bit (128 evals per block) or one eval per AES round.  crypto.cipher.aes supplies the S-box.

shlibs.import crypto.cipher.aes data.bytes.valid data.array.clear data.array.push

# The generated expressions.  Each is a string of semicolon-separated assignments; dash has no comma
# operator, so an eval is the only way to apply a whole step with one command.
__GCM_SET_X=
__GCM_SET_IV=
__GCM_SET_TAG=
__GCM_ZERO_Y=
__GCM_ZERO_V=
__GCM_T_FROM_XY=
__GCM_Y_FROM_Z=
__GCM_SET_H=
__GCM_CRYPT_SEAL=
__GCM_CRYPT_OPEN=
__GCM_PUSH_OUT=
__GCM_PUSH_TAG=
__GCM_TAG_OUT=

# __crypto_aead_gcm_setexpr PREFIX COUNT   build "__GCM_SETEXPR": assign scalars PREFIX0.. to
# positional parameters $1.. (needed because $10 is ${1}0 in POSIX shell).
__crypto_aead_gcm_setexpr() {
    local __sx_prefix=$1 __sx_n=$2 __sx_j=0 __sx_p __sx_arg __sx_e=
    while [ $__sx_j -lt $__sx_n ]; do
        __sx_p=$((__sx_j + 1))
        if [ $__sx_p -lt 10 ]; then
            __sx_arg=\$$__sx_p
        else
            __sx_arg=\${$__sx_p}
        fi
        __sx_e="$__sx_e $__sx_prefix$__sx_j=$__sx_arg;"
        __sx_j=$((__sx_j + 1))
    done
    __GCM_SETEXPR=$__sx_e
}

__crypto_aead_gcm_init() {
    [ -n "$__GCM_SET_X" ] && return 0
    local __gi_i __gi_j __gi_k __gi_p __gi_arg __gi_e

    __crypto_aead_gcm_setexpr __GC_X 16; __GCM_SET_X=$__GCM_SETEXPR
    __crypto_aead_gcm_setexpr __GC_IV 12; __GCM_SET_IV=$__GCM_SETEXPR
    __crypto_aead_gcm_setexpr __GC_TAG 16; __GCM_SET_TAG=$__GCM_SETEXPR

    # These pieces are needed separately: Y=0 at the start, T=Y^X and V=H for a multiply, Y=Z at
    # the end of a multiply, and H=AES(0) once per call.
    __GCM_ZERO_Y=
    __GCM_ZERO_V=
    __GCM_T_FROM_XY=
    __GCM_Y_FROM_Z=
    __GCM_SET_H=
    __GCM_TAG_OUT=
    __gi_j=0
    while [ $__gi_j -lt 16 ]; do
        __GCM_ZERO_Y="$__GCM_ZERO_Y __GC_Y$__gi_j=0;"
        __GCM_ZERO_V="$__GCM_ZERO_V __GC_Z$__gi_j=0; __GC_V$__gi_j=\$__GC_H$__gi_j;"
        __GCM_T_FROM_XY="$__GCM_T_FROM_XY __GC_T$__gi_j=\$((__GC_Y$__gi_j ^ __GC_X$__gi_j));"
        __GCM_Y_FROM_Z="$__GCM_Y_FROM_Z __GC_Y$__gi_j=\$__GC_Z$__gi_j;"
        __GCM_SET_H="$__GCM_SET_H __GC_H$__gi_j=\$__GC_O$__gi_j;"
        __GCM_TAG_OUT="$__GCM_TAG_OUT __GC_TAGOUT$__gi_j=\$((__GC_O$__gi_j ^ __GC_Y$__gi_j));"
        __gi_j=$((__gi_j + 1))
    done

    # Counter mode: seal hashes the ciphertext it produces, open hashes the ciphertext it reads.
    __GCM_CRYPT_SEAL=
    __GCM_CRYPT_OPEN=
    __gi_j=0
    while [ $__gi_j -lt 16 ]; do
        __gi_p=$((__gi_j + 1))
        if [ $__gi_p -lt 10 ]; then
            __gi_arg=\$$__gi_p
        else
            __gi_arg=\${$__gi_p}
        fi
        __GCM_CRYPT_SEAL="$__GCM_CRYPT_SEAL __GC_X$__gi_j=\$(( $__gi_arg ^ __GC_O$__gi_j )); __GC_OUT$__gi_j=\$__GC_X$__gi_j;"
        __GCM_CRYPT_OPEN="$__GCM_CRYPT_OPEN __GC_X$__gi_j=$__gi_arg; __GC_OUT$__gi_j=\$(( $__gi_arg ^ __GC_O$__gi_j ));"
        __gi_j=$((__gi_j + 1))
    done
    __GCM_PUSH_OUT='data.array.push "$__gc_outn"'
    __GCM_PUSH_TAG='data.array.clear "$__gc_tagn"; data.array.push "$__gc_tagn"'
    __gi_j=0
    while [ $__gi_j -lt 16 ]; do
        __GCM_PUSH_OUT="$__GCM_PUSH_OUT \"\$__GC_OUT$__gi_j\""
        __GCM_PUSH_TAG="$__GCM_PUSH_TAG \"\$__GC_TAGOUT$__gi_j\""
        __gi_j=$((__gi_j + 1))
    done

    # One expression per byte of the GHASH multiplier's input.  Algorithm 1 of the GCM spec:
    # Z = 0; V = H; for each bit of T (MSB first): if bit, Z ^= V; V = rightshift(V) ^ (LSB ? R : 0).
    # R's only nonzero byte is 0xe1 = 225 in the high byte; a right shift loses a bit to the next
    # byte, which the expression picks up from the following byte before it is shifted.
    __gi_i=0
    while [ $__gi_i -lt 16 ]; do
        __gi_e="__GC_B=\$(( (__GC_T$__gi_i >> __GC_BIT_SHIFT) & 1 ));"
        __gi_j=0
        while [ $__gi_j -lt 16 ]; do
            __gi_e="$__gi_e __GC_Z$__gi_j=\$((__GC_Z$__gi_j ^ __GC_B * __GC_V$__gi_j));"
            __gi_j=$((__gi_j + 1))
        done
        __gi_e="$__gi_e __GC_C=\$((__GC_V15 & 1));"
        # A right shift carries the low bit of the preceding (more significant) byte into the high
        # bit of the next one; the bit leaving byte 15 reduces through 0xe1 in the high byte.  Update
        # from the low end so every assignment still reads the old value of the preceding byte.
        __gi_j=15
        while [ $__gi_j -ge 1 ]; do
            __gi_k=$((__gi_j - 1))
            __gi_e="$__gi_e __GC_V$__gi_j=\$(( (__GC_V$__gi_j >> 1) | ((__GC_V$__gi_k & 1) << 7) ));"
            __gi_j=$((__gi_j - 1))
        done
        __gi_e="$__gi_e __GC_V0=\$(( (__GC_V0 >> 1) ^ (225 * __GC_C) ));"
        eval "__GCM_BIT_$__gi_i=\$__gi_e"
        __gi_i=$((__gi_i + 1))
    done
    unset __gi_e
}

# __crypto_aead_gcm_keyinit KEY   expand AES-128's 44 words into 176 round-key bytes in __GC_RK*.
__crypto_aead_gcm_keyinit() {
    local __gk_list __gk_i __gk_t __gk_b
    data.bytes.valid "$1" __gk_list || return 2
    set -- $__gk_list
    [ $# -eq 16 ] || return 2
    __crypto_cipher_aes_init

    __gk_i=0
    while [ $__gk_i -lt 4 ]; do
        eval "__GC_W$__gk_i=\$(( ($1<<24) | ($2<<16) | ($3<<8) | $4 ))"
        shift 4
        __gk_i=$((__gk_i + 1))
    done

    set -- 1 2 4 8 16 32 64 128 27 54        # rcon for words 4, 8, ... 40
    __gk_i=4
    while [ $__gk_i -lt 44 ]; do
        eval "__GC_T=\$__GC_W$((__gk_i - 1))"
        __gk_t=$__GC_T
        eval "__GC_SUB=\$(( \${__AES_S_$(( (__gk_t >> 16) & 255 ))} << 24 | \${__AES_S_$(( (__gk_t >> 8) & 255 ))} << 16 | \${__AES_S_$(( __gk_t & 255 ))} << 8 | \${__AES_S_$(( __gk_t >> 24 ))} ))"
        eval "__GC_W$__gk_i=\$(( __GC_W$((__gk_i - 4)) ^ __GC_SUB ^ ($1 << 24) ))"
        shift
        eval "__GC_W$((__gk_i + 1))=\$(( __GC_W$((__gk_i - 3)) ^ __GC_W$__gk_i ))"
        eval "__GC_W$((__gk_i + 2))=\$(( __GC_W$((__gk_i - 2)) ^ __GC_W$((__gk_i + 1)) ))"
        eval "__GC_W$((__gk_i + 3))=\$(( __GC_W$((__gk_i - 1)) ^ __GC_W$((__gk_i + 2)) ))"
        __gk_i=$((__gk_i + 4))
    done

    __gk_i=0
    while [ $__gk_i -lt 44 ]; do
        eval "__GC_WORD=\$__GC_W$__gk_i"
        __gk_b=$((__gk_i * 4))
        eval "__GC_RK$__gk_b=\$(( (__GC_WORD >> 24) & 255 )); __GC_RK$((__gk_b + 1))=\$(( (__GC_WORD >> 16) & 255 )); __GC_RK$((__gk_b + 2))=\$(( (__GC_WORD >> 8) & 255 )); __GC_RK$((__gk_b + 3))=\$(( __GC_WORD & 255 ));"
        __gk_i=$((__gk_i + 1))
    done
}

# __crypto_aead_gcm_aes_block B0..B15   encrypt one block with __GC_RK*; result in __GC_O0..15.
__crypto_aead_gcm_aes_block() {
    [ $# -eq 16 ] || return 2
    local s0 s1 s2 s3 s4 s5 s6 s7 s8 s9 s10 s11 s12 s13 s14 s15
    local rnd t1 t2 t3 a0 a1 a2 a3 tt x0 x1 x2 x3 b

    s0=$(( $1 ^ __GC_RK0 )); s1=$(( $2 ^ __GC_RK1 )); s2=$(( $3 ^ __GC_RK2 )); s3=$(( $4 ^ __GC_RK3 ))
    s4=$(( $5 ^ __GC_RK4 )); s5=$(( $6 ^ __GC_RK5 )); s6=$(( $7 ^ __GC_RK6 )); s7=$(( $8 ^ __GC_RK7 ))
    s8=$(( $9 ^ __GC_RK8 )); s9=$(( ${10} ^ __GC_RK9 )); s10=$(( ${11} ^ __GC_RK10 )); s11=$(( ${12} ^ __GC_RK11 ))
    s12=$(( ${13} ^ __GC_RK12 )); s13=$(( ${14} ^ __GC_RK13 )); s14=$(( ${15} ^ __GC_RK14 )); s15=$(( ${16} ^ __GC_RK15 ))

    rnd=1
    while [ $rnd -le 9 ]; do
        eval "s0=\$__AES_S_$s0; s1=\$__AES_S_$s1; s2=\$__AES_S_$s2; s3=\$__AES_S_$s3; s4=\$__AES_S_$s4; s5=\$__AES_S_$s5; s6=\$__AES_S_$s6; s7=\$__AES_S_$s7; s8=\$__AES_S_$s8; s9=\$__AES_S_$s9; s10=\$__AES_S_$s10; s11=\$__AES_S_$s11; s12=\$__AES_S_$s12; s13=\$__AES_S_$s13; s14=\$__AES_S_$s14; s15=\$__AES_S_$s15"
        t1=$s1; s1=$s5; s5=$s9; s9=$s13; s13=$t1
        t1=$s2; t2=$s6; s2=$s10; s6=$s14; s10=$t1; s14=$t2
        t1=$s3; t2=$s7; t3=$s11; s3=$s15; s7=$t1; s11=$t2; s15=$t3

        a0=$s0; a1=$s1; a2=$s2; a3=$s3; tt=$((a0 ^ a1 ^ a2 ^ a3))
        x0=$(( ((a0^a1)<<1&255) ^ (((a0^a1)&0x80)?0x1b:0) ))
        x1=$(( ((a1^a2)<<1&255) ^ (((a1^a2)&0x80)?0x1b:0) ))
        x2=$(( ((a2^a3)<<1&255) ^ (((a2^a3)&0x80)?0x1b:0) ))
        x3=$(( ((a3^a0)<<1&255) ^ (((a3^a0)&0x80)?0x1b:0) ))
        s0=$((a0 ^ tt ^ x0)); s1=$((a1 ^ tt ^ x1)); s2=$((a2 ^ tt ^ x2)); s3=$((a3 ^ tt ^ x3))

        a0=$s4; a1=$s5; a2=$s6; a3=$s7; tt=$((a0 ^ a1 ^ a2 ^ a3))
        x0=$(( ((a0^a1)<<1&255) ^ (((a0^a1)&0x80)?0x1b:0) ))
        x1=$(( ((a1^a2)<<1&255) ^ (((a1^a2)&0x80)?0x1b:0) ))
        x2=$(( ((a2^a3)<<1&255) ^ (((a2^a3)&0x80)?0x1b:0) ))
        x3=$(( ((a3^a0)<<1&255) ^ (((a3^a0)&0x80)?0x1b:0) ))
        s4=$((a0 ^ tt ^ x0)); s5=$((a1 ^ tt ^ x1)); s6=$((a2 ^ tt ^ x2)); s7=$((a3 ^ tt ^ x3))

        a0=$s8; a1=$s9; a2=$s10; a3=$s11; tt=$((a0 ^ a1 ^ a2 ^ a3))
        x0=$(( ((a0^a1)<<1&255) ^ (((a0^a1)&0x80)?0x1b:0) ))
        x1=$(( ((a1^a2)<<1&255) ^ (((a1^a2)&0x80)?0x1b:0) ))
        x2=$(( ((a2^a3)<<1&255) ^ (((a2^a3)&0x80)?0x1b:0) ))
        x3=$(( ((a3^a0)<<1&255) ^ (((a3^a0)&0x80)?0x1b:0) ))
        s8=$((a0 ^ tt ^ x0)); s9=$((a1 ^ tt ^ x1)); s10=$((a2 ^ tt ^ x2)); s11=$((a3 ^ tt ^ x3))

        a0=$s12; a1=$s13; a2=$s14; a3=$s15; tt=$((a0 ^ a1 ^ a2 ^ a3))
        x0=$(( ((a0^a1)<<1&255) ^ (((a0^a1)&0x80)?0x1b:0) ))
        x1=$(( ((a1^a2)<<1&255) ^ (((a1^a2)&0x80)?0x1b:0) ))
        x2=$(( ((a2^a3)<<1&255) ^ (((a2^a3)&0x80)?0x1b:0) ))
        x3=$(( ((a3^a0)<<1&255) ^ (((a3^a0)&0x80)?0x1b:0) ))
        s12=$((a0 ^ tt ^ x0)); s13=$((a1 ^ tt ^ x1)); s14=$((a2 ^ tt ^ x2)); s15=$((a3 ^ tt ^ x3))

        b=$((rnd << 4))
        eval "s0=\$((s0 ^ __GC_RK$b)); s1=\$((s1 ^ __GC_RK$((b+1)))); s2=\$((s2 ^ __GC_RK$((b+2)))); s3=\$((s3 ^ __GC_RK$((b+3)))); s4=\$((s4 ^ __GC_RK$((b+4)))); s5=\$((s5 ^ __GC_RK$((b+5)))); s6=\$((s6 ^ __GC_RK$((b+6)))); s7=\$((s7 ^ __GC_RK$((b+7)))); s8=\$((s8 ^ __GC_RK$((b+8)))); s9=\$((s9 ^ __GC_RK$((b+9)))); s10=\$((s10 ^ __GC_RK$((b+10)))); s11=\$((s11 ^ __GC_RK$((b+11)))); s12=\$((s12 ^ __GC_RK$((b+12)))); s13=\$((s13 ^ __GC_RK$((b+13)))); s14=\$((s14 ^ __GC_RK$((b+14)))); s15=\$((s15 ^ __GC_RK$((b+15))))"
        rnd=$((rnd + 1))
    done

    eval "s0=\$__AES_S_$s0; s1=\$__AES_S_$s1; s2=\$__AES_S_$s2; s3=\$__AES_S_$s3; s4=\$__AES_S_$s4; s5=\$__AES_S_$s5; s6=\$__AES_S_$s6; s7=\$__AES_S_$s7; s8=\$__AES_S_$s8; s9=\$__AES_S_$s9; s10=\$__AES_S_$s10; s11=\$__AES_S_$s11; s12=\$__AES_S_$s12; s13=\$__AES_S_$s13; s14=\$__AES_S_$s14; s15=\$__AES_S_$s15"
    t1=$s1; s1=$s5; s5=$s9; s9=$s13; s13=$t1
    t1=$s2; t2=$s6; s2=$s10; s6=$s14; s10=$t1; s14=$t2
    t1=$s3; t2=$s7; t3=$s11; s3=$s15; s7=$t1; s11=$t2; s15=$t3

    s0=$((s0 ^ __GC_RK160)); s1=$((s1 ^ __GC_RK161)); s2=$((s2 ^ __GC_RK162)); s3=$((s3 ^ __GC_RK163))
    s4=$((s4 ^ __GC_RK164)); s5=$((s5 ^ __GC_RK165)); s6=$((s6 ^ __GC_RK166)); s7=$((s7 ^ __GC_RK167))
    s8=$((s8 ^ __GC_RK168)); s9=$((s9 ^ __GC_RK169)); s10=$((s10 ^ __GC_RK170)); s11=$((s11 ^ __GC_RK171))
    s12=$((s12 ^ __GC_RK172)); s13=$((s13 ^ __GC_RK173)); s14=$((s14 ^ __GC_RK174)); s15=$((s15 ^ __GC_RK175))

    eval "__GC_O0=\$s0; __GC_O1=\$s1; __GC_O2=\$s2; __GC_O3=\$s3; __GC_O4=\$s4; __GC_O5=\$s5; __GC_O6=\$s6; __GC_O7=\$s7; __GC_O8=\$s8; __GC_O9=\$s9; __GC_O10=\$s10; __GC_O11=\$s11; __GC_O12=\$s12; __GC_O13=\$s13; __GC_O14=\$s14; __GC_O15=\$s15"
}

# __crypto_aead_gcm_counter COUNT   J0/CTR block: the 12 IV bytes followed by COUNT as 32-bit BE.
__crypto_aead_gcm_counter() {
    local __ga_c=$1
    eval "__GC_CB0=\$__GC_IV0; __GC_CB1=\$__GC_IV1; __GC_CB2=\$__GC_IV2; __GC_CB3=\$__GC_IV3; __GC_CB4=\$__GC_IV4; __GC_CB5=\$__GC_IV5; __GC_CB6=\$__GC_IV6; __GC_CB7=\$__GC_IV7; __GC_CB8=\$__GC_IV8; __GC_CB9=\$__GC_IV9; __GC_CB10=\$__GC_IV10; __GC_CB11=\$__GC_IV11;"
    eval "__GC_CB12=\$(( (__ga_c >> 24) & 255 )); __GC_CB13=\$(( (__ga_c >> 16) & 255 )); __GC_CB14=\$(( (__ga_c >> 8) & 255 )); __GC_CB15=\$(( __ga_c & 255 ));"
}

# __crypto_aead_gcm_ghash_block   __GC_X0..15 is the block; state __GC_Y0..15, H in __GC_H0..15.
__crypto_aead_gcm_ghash_block() {
    local __gm_i __gm_idx __gm_bit __gm_expr
    eval "$__GCM_T_FROM_XY"
    eval "$__GCM_ZERO_V"
    __gm_i=0
    while [ $__gm_i -lt 128 ]; do
        __gm_idx=$((__gm_i / 8))
        __gm_bit=$((7 - __gm_i % 8))
        __GC_BIT_SHIFT=$__gm_bit
        # An indirect expansion inside eval would be field-split; copy it in an assignment first.
        eval "__gm_expr=\$__GCM_BIT_$__gm_idx"
        eval "$__gm_expr"
        __gm_i=$((__gm_i + 1))
    done
    eval "$__GCM_Y_FROM_Z"
}

# __crypto_aead_gcm_core OPEN KEY IV AAD IN OUT TAG   OPEN=1 also checks TAG (the caller's OK flag is
# set by __crypto_aead_gcm_decrypt).  OUT may be IN: every input is read before OUT is cleared.
__crypto_aead_gcm_core() {
    [ $# -eq 7 ] || return 2
    local __gc_open=$1 __gc_kn=$2 __gc_ivn=$3 __gc_an=$4 __gc_in=$5 __gc_outn=$6 __gc_tagn=$7
    local __gc_klist __gc_ivlist __gc_alist __gc_ilist __gc_tglist
    local __gc_alen __gc_len __gc_i __gc_r __gc_c=2 __gc_diff __gc_v __gc_ab __gc_lb __gc_cmd

    data.bytes.valid "$__gc_kn" __gc_klist || return 2
    data.bytes.valid "$__gc_ivn" __gc_ivlist || return 2
    data.bytes.valid "$__gc_an" __gc_alist || return 2
    data.bytes.valid "$__gc_in" __gc_ilist || return 2
    shlibs.isvarname "$__gc_outn" "$__gc_tagn" || return 2

    set -- $__gc_klist
    [ $# -eq 16 ] || return 2
    set -- $__gc_ivlist
    [ $# -eq 12 ] || return 2
    __crypto_aead_gcm_init
    eval "$__GCM_SET_IV"

    if [ "$__gc_open" -eq 1 ]; then
        data.bytes.valid "$__gc_tagn" __gc_tglist || return 2
        set -- $__gc_tglist
        [ $# -eq 16 ] || return 2
        eval "$__GCM_SET_TAG"
    fi

    __crypto_aead_gcm_keyinit "$__gc_kn" || return 2

    # H = AES_K(0), needed by the first GHASH block (the AAD, if any).
    set -- 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
    __crypto_aead_gcm_aes_block "$@"
    eval "$__GCM_SET_H"

    # GHASH over the additional data.
    eval "$__GCM_ZERO_Y"
    set -- $__gc_alist
    __gc_alen=$#
    while [ $# -ge 16 ]; do
        eval "$__GCM_SET_X"
        __crypto_aead_gcm_ghash_block
        shift 16
    done
    if [ $# -gt 0 ]; then
        __gc_i=$#
        while [ $__gc_i -lt 16 ]; do set -- "$@" 0; __gc_i=$((__gc_i + 1)); done
        eval "$__GCM_SET_X"
        __crypto_aead_gcm_ghash_block
    fi

    # Counter mode and GHASH over the ciphertext.
    set -- $__gc_ilist
    __gc_len=$#
    data.array.clear "$__gc_outn" || return 2
    while [ $# -ge 16 ]; do
        __crypto_aead_gcm_counter "$__gc_c"
        __crypto_aead_gcm_aes_block "$__GC_CB0" "$__GC_CB1" "$__GC_CB2" "$__GC_CB3" \
            "$__GC_CB4" "$__GC_CB5" "$__GC_CB6" "$__GC_CB7" "$__GC_CB8" "$__GC_CB9" \
            "$__GC_CB10" "$__GC_CB11" "$__GC_CB12" "$__GC_CB13" "$__GC_CB14" "$__GC_CB15"
        if [ "$__gc_open" -eq 1 ]; then
            eval "$__GCM_CRYPT_OPEN"
        else
            eval "$__GCM_CRYPT_SEAL"
        fi
        eval "$__GCM_PUSH_OUT"
        __crypto_aead_gcm_ghash_block
        shift 16
        __gc_c=$((__gc_c + 1))
    done
    if [ $# -gt 0 ]; then
        __gc_r=$#
        __gc_i=$#
        while [ $__gc_i -lt 16 ]; do set -- "$@" 0; __gc_i=$((__gc_i + 1)); done
        __crypto_aead_gcm_counter "$__gc_c"
        __crypto_aead_gcm_aes_block "$__GC_CB0" "$__GC_CB1" "$__GC_CB2" "$__GC_CB3" \
            "$__GC_CB4" "$__GC_CB5" "$__GC_CB6" "$__GC_CB7" "$__GC_CB8" "$__GC_CB9" \
            "$__GC_CB10" "$__GC_CB11" "$__GC_CB12" "$__GC_CB13" "$__GC_CB14" "$__GC_CB15"
        if [ "$__gc_open" -eq 1 ]; then
            eval "$__GCM_CRYPT_OPEN"
        else
            eval "$__GCM_CRYPT_SEAL"
        fi
        # GHASH pads the final ciphertext block with zeros; the seal expression above left keystream
        # bytes in the positions past the real data.
        __gc_i=$__gc_r
        while [ $__gc_i -lt 16 ]; do
            eval "__GC_X$__gc_i=0"
            __gc_i=$((__gc_i + 1))
        done
        __gc_cmd='data.array.push "$__gc_outn"'
        __gc_i=0
        while [ $__gc_i -lt $__gc_r ]; do
            __gc_cmd="$__gc_cmd \"\$__GC_OUT$__gc_i\""
            __gc_i=$((__gc_i + 1))
        done
        eval "$__gc_cmd"
        __crypto_aead_gcm_ghash_block
    fi

    # Length block: 64-bit AAD bit length, then 64-bit data bit length (both fit in 32 bits here).
    __gc_ab=$((__gc_alen * 8))
    __gc_lb=$((__gc_len * 8))
    eval "__GC_X0=0; __GC_X1=0; __GC_X2=0; __GC_X3=0; __GC_X4=\$(( (__gc_ab >> 24) & 255 )); __GC_X5=\$(( (__gc_ab >> 16) & 255 )); __GC_X6=\$(( (__gc_ab >> 8) & 255 )); __GC_X7=\$(( __gc_ab & 255 )); __GC_X8=0; __GC_X9=0; __GC_X10=0; __GC_X11=0; __GC_X12=\$(( (__gc_lb >> 24) & 255 )); __GC_X13=\$(( (__gc_lb >> 16) & 255 )); __GC_X14=\$(( (__gc_lb >> 8) & 255 )); __GC_X15=\$(( __gc_lb & 255 ));"
    __crypto_aead_gcm_ghash_block

    # Tag = AES_K(J0) XOR GHASH.
    __crypto_aead_gcm_counter 1
    __crypto_aead_gcm_aes_block "$__GC_CB0" "$__GC_CB1" "$__GC_CB2" "$__GC_CB3" \
        "$__GC_CB4" "$__GC_CB5" "$__GC_CB6" "$__GC_CB7" "$__GC_CB8" "$__GC_CB9" \
        "$__GC_CB10" "$__GC_CB11" "$__GC_CB12" "$__GC_CB13" "$__GC_CB14" "$__GC_CB15"
    eval "$__GCM_TAG_OUT"
    if [ "$__gc_open" -eq 1 ]; then
        __gc_diff=0
        __gc_i=0
        while [ $__gc_i -lt 16 ]; do
            eval "__gc_v=\$((__GC_TAGOUT$__gc_i ^ __GC_TAG$__gc_i))"
            __gc_diff=$((__gc_diff | __gc_v))
            __gc_i=$((__gc_i + 1))
        done
        [ $__gc_diff -eq 0 ] || return 1
    else
        eval "$__GCM_PUSH_TAG"
    fi
}

__crypto_aead_gcm_crypt() {
    __crypto_aead_gcm_core 0 "$@"
}

__crypto_aead_gcm_decrypt() {
    if __crypto_aead_gcm_core 1 "$1" "$2" "$3" "$4" "$6" "$5"; then
        set -- "${7:-}" 1
    else
        set -- "${7:-}" 0
    fi
    [ -z "$1" ] || eval "$1=$2"
}

__crypto_aead_gcmseal() {
    data.array.isarray "$5" || return 2   # a data.array made by data.array.global or data.array.local
    data.array.isarray "$6" || return 2   # a data.array made by data.array.global or data.array.local
    [ $# -eq 6 ] || return 2
    __crypto_aead_gcm_crypt "$@"
}
