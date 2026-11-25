shlibs.import data.array.local
shlibs.import data.array.isarray

# See sha256 for the contract.  sh: pure POSIX shell (dash), no native arrays.  The input bytes come
# from a data.array.* proxy through data.bytes.valid (one call, then positional parameters); the padded
# message is edited in that proxy by crypto.hash.md_pad.  As in sha256.zsh, one 64-byte block is one
# generated expression over scalars (_w0.._w15, _H0.._H7, the renamed registers), so there is no array
# indexing in the hot loop.  dash has no comma operator in arithmetic, so the expression is a string of
# semicolon-separated assignments, evaluated with one eval per block.  A 64-round block is about 32 KB.
shlibs.import crypto.hash._common crypto.hash.md_pad data.bytes.valid data.bytes.fromwords

# Round constants, as arithmetic literals (a space-separated list: shell has no arrays here).
__CRYPTO_HASH_SHA256_K='0x428a2f98 0x71374491 0xb5c0fbcf 0xe9b5dba5 0x3956c25b 0x59f111f1 0x923f82a4 0xab1c5ed5 0xd807aa98 0x12835b01 0x243185be 0x550c7dc3 0x72be5d74 0x80deb1fe 0x9bdc06a7 0xc19bf174 0xe49b69c1 0xefbe4786 0x0fc19dc6 0x240ca1cc 0x2de92c6f 0x4a7484aa 0x5cb0a9dc 0x76f988da 0x983e5152 0xa831c66d 0xb00327c8 0xbf597fc7 0xc6e00bf3 0xd5a79147 0x06ca6351 0x14292967 0x27b70a85 0x2e1b2138 0x4d2c6dfc 0x53380d13 0x650a7354 0x766a0abb 0x81c2c92e 0x92722c85 0xa2bfe8a1 0xa81a664b 0xc24b8b70 0xc76c51a3 0xd192e819 0xd6990624 0xf40e3585 0x106aa070 0x19a4c116 0x1e376c08 0x2748774c 0x34b0bcb5 0x391c0cb3 0x4ed8aa4a 0x5b9cca4f 0x682e6ff3 0x748f82ee 0x78a5636f 0x84c87814 0x8cc70208 0x90befffa 0xa4506ceb 0xbef9a3f7 0xc67178f2'

__CRYPTO_HASH_SHA256_BLOCK=

# Generated once, when this file is sourced.  Words are masked to 32 bits and rotated by doubling
# them (X = x | x<<32): rotr(x,n) is then the low 32 bits of X>>n, so a sigma's three rotations share
# one mask.  Round i uses the register names of the rotating a..h mapping, so the SHA moves are just
# names in the generated text.  For i >= 16 the schedule overwrites _w(i%16) in place; the other words
# it reads are at (i+1)%16 (w[i-15]), (i+14)%16 (w[i-2]) and (i+9)%16 (w[i-7]).
__crypto_hash_sha256_init() {
    local __si_i __si_j __si_k __si_e= __si_W __si_X __si_Y __si_Z
    local __si_A __si_B __si_C __si_D __si_E __si_F __si_G __si_H __si_p1 __si_p2 __si_p3 __si_p4
    set -- $__CRYPTO_HASH_SHA256_K

    __si_e="${__si_e}_a=\$((_H0));_b=\$((_H1));_c=\$((_H2));_d=\$((_H3));"
    __si_e="${__si_e}_e=\$((_H4));_f=\$((_H5));_g=\$((_H6));_h=\$((_H7));"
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
    while [ $__si_i -lt 64 ]; do
        __si_k=$1
        shift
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
            __si_e="${__si_e}_X=\$(($__si_X|$__si_X<<32));"
            __si_e="${__si_e}_Y=\$(($__si_Y|$__si_Y<<32));"
            __si_e="${__si_e}$__si_W=\$(( ($__si_W + $__si_Z + (((_X>>7^_X>>18)&4294967295)^($__si_X>>3)) + (((_Y>>17^_Y>>19)&4294967295)^($__si_Y>>10))) & 4294967295 ));"
        else
            __si_W=_w$__si_i
        fi
        # t = h + S1(e) + Ch(e,f,g) + K[i] + w[i];  d += t;  h = t + S0(a) + Maj(a,b,c)
        __si_e="${__si_e}_X=\$(($__si_E|$__si_E<<32));"
        __si_e="${__si_e}_t=\$(( $__si_H + $__si_k + $__si_W + ($__si_G^$__si_E&($__si_F^$__si_G)) + ((_X>>6^_X>>11^_X>>25)&4294967295) ));"
        __si_e="${__si_e}$__si_D=\$(( ($__si_D + _t) & 4294967295 ));"
        __si_e="${__si_e}_X=\$(($__si_A|$__si_A<<32));"
        __si_e="${__si_e}$__si_H=\$(( (_t + ($__si_A&$__si_B|$__si_C&($__si_A|$__si_B)) + ((_X>>2^_X>>13^_X>>22)&4294967295)) & 4294967295 ));"
        __si_i=$((__si_i + 1))
    done
    __si_e="${__si_e}_H0=\$(( (_H0 + _a) & 4294967295 ));_H1=\$(( (_H1 + _b) & 4294967295 ));"
    __si_e="${__si_e}_H2=\$(( (_H2 + _c) & 4294967295 ));_H3=\$(( (_H3 + _d) & 4294967295 ));"
    __si_e="${__si_e}_H4=\$(( (_H4 + _e) & 4294967295 ));_H5=\$(( (_H5 + _f) & 4294967295 ));"
    __si_e="${__si_e}_H6=\$(( (_H6 + _g) & 4294967295 ));_H7=\$(( (_H7 + _h) & 4294967295 ));"
    __CRYPTO_HASH_SHA256_BLOCK=$__si_e
}
__crypto_hash_sha256_init

__crypto_hash_sha256() { # IN OUT
  data.array.local __crypto_hash_sha256_m
  data.array.isarray "$2" || return 2   # a data.array made by data.array.global or data.array.local
    [ $# -eq 2 ] || return 2
    shlibs.isvarname "$1" || return 2
    shlibs.isvarname "$2" || return 2
    local _s_in=$1 _s_out=$2 __sha_n __sha_bytes
    # Every local starts with "_" so none can shadow the caller's names.  The initial state is decimal
    # (math.int64, used by data.bytes.fromwords, reads decimal only).
    local _H0=1779033703 _H1=3144134277 _H2=1013904242 _H3=2773480762 \
          _H4=1359893119 _H5=2600822924 _H6=528734635 _H7=1541459225
    local _a _b _c _d _e _f _g _h _t _X _Y \
          _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15

    __crypto_hash_copy_in "$_s_in" __crypto_hash_sha256_m || return 2
    crypto.hash.md_pad __crypto_hash_sha256_m 64 8 || return 2
    data.bytes.valid __crypto_hash_sha256_m __sha_bytes || return 2
    eval "set -- $__sha_bytes"

    while [ $# -ge 64 ]; do
        eval "$__CRYPTO_HASH_SHA256_BLOCK"
        shift 64
    done
    data.bytes.fromwords 4 "$_s_out" be "$_H0" "$_H1" "$_H2" "$_H3" "$_H4" "$_H5" "$_H6" "$_H7"
}
