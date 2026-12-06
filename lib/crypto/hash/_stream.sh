# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray
shlibs.import crypto.hash._state crypto.hash.md_pad data.bytes.valid data.bytes.fromwords
shlibs.import data.array.local data.array.fill data.array.append data.array.length data.array.undeclare

# crypto.hash._stream: the update and final steps of the incremental hashes (crypto.hash.md5, .sha1,
# .sha256 and .sha384), around each hash's own compression routine, which stays specialized
# (CRYPTO.md #2).  See _stream for the parameters (WORDS BLOCK NAME UNAME, and PAD DIGEST for final).
#
# sh (dash): no arrays and no comma operator, so the block is the hash's generated text of POSIX
# assignments, __CRYPTO_HASH_UNAME_BLOCK, eval'd once per BLOCK bytes over the positional parameters
# ($1..$64 or $1..$128), with the words in _H0..: every name any of the four blocks uses is a local
# here.  A 128-byte-block hash's 64-bit words are made of, and split back into, the state's halves.

# __crypto_hash_stream_swords N BLOCK   make, once per N and BLOCK, the text that moves N state
# numbers between the positional parameters and _H0..: __CRYPTO_HASH_STREAM_SIN<N>_<BLOCK> ("_H0=${1}
# .. _s_total=${N+1}", or for BLOCK 128 "_H0=$((${1}<<32|${2})) ..", eval'd) and
# __CRYPTO_HASH_STREAM_SOUT<N>_<BLOCK> ('"$_H0" ..', or '"$((_H0>>32&4294967295))" "$((_H0&4294967295))"
# ..', eval'd into set -- or the state text).
__crypto_hash_stream_swords() {
    local i=0 a= o=
    if [ "$2" -eq 128 ]; then
        while [ $i -lt $(($1 / 2)) ]; do
            a="$a _H$i=\$((\${$((2 * i + 1))}<<32|\${$((2 * i + 2))}))"
            o="$o \"\$((_H$i>>32&4294967295))\" \"\$((_H$i&4294967295))\""
            i=$((i + 1))
        done
    else
        while [ $i -lt $1 ]; do
            a="$a _H$i=\${$((i + 1))}"
            o="$o \"\$_H$i\""
            i=$((i + 1))
        done
    fi
    a="$a _s_total=\${$(($1 + 1))}"
    eval "__CRYPTO_HASH_STREAM_SIN$1_$2=\$a __CRYPTO_HASH_STREAM_SOUT$1_$2=\${o# }"
}

# __crypto_hash_stream_update STATEVAR ARRAYVAR WORDS BLOCK NAME UNAME   see _stream
__crypto_hash_stream_update() {
    shlibs.isvarname "$1" || return 2
    data.array.isarray "$2" || return 2
    local IFS=' 	
' _s_st=$1 _s_arr=$2 _s_t _s_in _s_total _s_k _s_w=$3 _s_bl=$4 _s_bv=__CRYPTO_HASH_${6}_BLOCK _s_b _s_i _s_a _s_o
    local _H0 _H1 _H2 _H3 _H4 _H5 _H6 _H7 _a _b _c _d _e _f _g _h _t _x _X _Y \
          _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
    eval "_s_t=\${$1-}"
    __crypto_hash_state_text "$_s_t" || return 2
    # the block is evaluated through its name: dash takes about 190 us to copy SHA-256's 24 KB of text
    eval "_s_b=\${$_s_bv:+x}"
    [ -n "$_s_b" ] || __crypto_hash_${5}_gen
    eval "_s_a=\${__CRYPTO_HASH_STREAM_SIN${_s_w}_$_s_bl-}"
    [ -n "$_s_a" ] || { __crypto_hash_stream_swords "$_s_w" "$_s_bl"; eval "_s_a=\$__CRYPTO_HASH_STREAM_SIN${_s_w}_$_s_bl"; }
    eval "_s_o=\$__CRYPTO_HASH_STREAM_SOUT${_s_w}_$_s_bl"
    set -- $_s_t
    [ $# -gt $_s_w ] && [ $# -le $((_s_w + _s_bl)) ] || return 2
    eval "$_s_a"
    shift $((_s_w + 1))
    [ $# -eq $((_s_total % _s_bl)) ] || return 2
    data.bytes.valid "$_s_arr" _s_in || return 2
    _s_k=$#
    eval "set -- \"\$@\" $_s_in"
    _s_total=$((_s_total + $# - _s_k))
    while [ $# -ge $_s_bl ]; do
        eval "eval \"\$$_s_bv\""
        shift $_s_bl
    done
    eval "_s_t=\"${_s_o# } \$_s_total\""
    [ $# -eq 0 ] || _s_t="$_s_t $*"
    eval "$_s_st=\$_s_t"
}

# __crypto_hash_stream_final STATEVAR OUT WORDS BLOCK NAME UNAME PAD DIGEST   see _stream.  The padded
# message is a data.array proxy, global under sh (data.array.local), so it is undeclared again on
# every way out.
__crypto_hash_stream_final() {
    data.array.local __crypto_hash_stream_final_m
    __crypto_hash_stream_final_sh "$@"
    set -- $?
    data.array.undeclare __crypto_hash_stream_final_m
    return "$1"
}
__crypto_hash_stream_final_sh() {
    shlibs.isvarname "$1" || return 2
    data.array.isarray "$2" || return 2
    local IFS=' 	
' _s_st=$1 _s_out=$2 _s_pad=$7 _s_d=$8 _s_t _s_in _s_total _s_w=$3 _s_bl=$4 _s_bv=__CRYPTO_HASH_${6}_BLOCK _s_b \
          _s_i _s_a _s_o _s_n _s_z _s_zeros _s_bits _s_v _s_wb
    local _H0 _H1 _H2 _H3 _H4 _H5 _H6 _H7 _a _b _c _d _e _f _g _h _t _x _X _Y \
          _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
    eval "_s_t=\${$1-}"
    __crypto_hash_state_text "$_s_t" || return 2
    # the block is evaluated through its name: dash takes about 190 us to copy SHA-256's 24 KB of text
    eval "_s_b=\${$_s_bv:+x}"
    [ -n "$_s_b" ] || __crypto_hash_${5}_gen
    eval "_s_a=\${__CRYPTO_HASH_STREAM_SIN${_s_w}_$_s_bl-}"
    [ -n "$_s_a" ] || { __crypto_hash_stream_swords "$_s_w" "$_s_bl"; eval "_s_a=\$__CRYPTO_HASH_STREAM_SIN${_s_w}_$_s_bl"; }
    # the digest leaves as whole words: for BLOCK 128 the first DIGEST/2 64-bit words, through the
    # text that writes _H0.. out unsplit (data.bytes.fromwords costs about 0.1 ms a word)
    _s_wb=4
    [ "$_s_bl" -ne 128 ] || _s_d=$((_s_d / 2)) _s_wb=8
    eval "_s_o=\${__CRYPTO_HASH_STREAM_SOUT${_s_d}_64-}"
    [ -n "$_s_o" ] || { __crypto_hash_stream_swords "$_s_d" 64; eval "_s_o=\$__CRYPTO_HASH_STREAM_SOUT${_s_d}_64"; }
    set -- $_s_t
    [ $# -gt $_s_w ] && [ $# -le $((_s_w + _s_bl)) ] || return 2
    eval "$_s_a"
    shift $((_s_w + 1))
    [ $# -eq $((_s_total % _s_bl)) ] || return 2
    data.array.fill __crypto_hash_stream_final_m "$@" || return 2
    if [ "$_s_pad" = le ]; then
        data.array.append __crypto_hash_stream_final_m 128 || return 2
        data.array.length __crypto_hash_stream_final_m _s_n || return 2
        _s_z=$(( (56 - _s_n % 64 + 64) % 64 ))
        _s_zeros=
        while [ $_s_z -gt 0 ]; do _s_zeros="$_s_zeros 0"; _s_z=$((_s_z - 1)); done
        _s_bits=$((_s_total * 8)) _s_i=0
        while [ $_s_i -lt 8 ]; do
            _s_zeros="$_s_zeros $(( (_s_bits >> (8 * _s_i)) & 255 ))"
            _s_i=$((_s_i + 1))
        done
        data.array.append __crypto_hash_stream_final_m $_s_zeros || return 2
    else
        crypto.hash.md_pad __crypto_hash_stream_final_m "$_s_bl" $((_s_bl / 8)) "$_s_total" || return 2
    fi
    data.bytes.valid __crypto_hash_stream_final_m _s_in || return 2
    eval "set -- $_s_in"
    while [ $# -ge $_s_bl ]; do
        eval "eval \"\$$_s_bv\""
        shift $_s_bl
    done
    eval "set -- $_s_o"
    data.bytes.fromwords "$_s_wb" "$_s_out" "$_s_pad" "$@" || return 2
    eval "$_s_st="
}
