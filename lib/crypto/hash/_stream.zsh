# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray
shlibs.import crypto.hash._state crypto.hash.md_pad data.bytes.fromwords

# crypto.hash._stream: the update and final steps of the incremental hashes (crypto.hash.md5, .sha1,
# .sha256 and .sha384), around each hash's own compression routine, which stays specialized
# (CRYPTO.md #2).  See _stream for the parameters (WORDS BLOCK NAME UNAME, and PAD DIGEST for final).
#
# zsh: the block is the hash's generated expression, __CRYPTO_HASH_UNAME_BLOCK (made by
# __crypto_hash_NAME_gen on first use, cut into pieces zsh can evaluate), evaluated once per BLOCK
# bytes on integer locals.  Every name any of the four expressions uses is declared here (the unused
# ones cost nothing); the words go into _H0.. and come out through $(( )), so that no text of the
# form 16#... (zsh's way of printing an integer first assigned a hex literal) reaches the state.  A
# 128-byte-block hash's 64-bit words are made of, and split back into, the state's 32-bit halves.

# __crypto_hash_stream_zwords N BLOCK   make, once per N and BLOCK, the text that moves N state
# numbers into _H0.. and back: __CRYPTO_HASH_STREAM_ZIN<N>_<BLOCK> ("_H0=_s_v[0],..,1", or for BLOCK
# 128 "_H0=_s_v[0]<<32|_s_v[1],..,1", evaluated as arithmetic) and __CRYPTO_HASH_STREAM_ZOUT<N>_<BLOCK>
# ('$(( _H0 )) ..', or '$(( _H0>>32&4294967295 )) $(( _H0&4294967295 )) ..', expanded with (e)).
# A loop per call cost 8% to 19% of a one-block hash.
__crypto_hash_stream_zwords() {
  local -i i
  local a= o=
  if (( $2 == 128 )); then
    for ((i = 0; i < $1 / 2; i++)); do
      a+="_H$i=_s_v[$((2 * i))]<<32|_s_v[$((2 * i + 1))],"
      o+="\$(( _H$i>>32&4294967295 )) \$(( _H$i&4294967295 )) "
    done
  else
    for ((i = 0; i < $1; i++)); do a+="_H$i=_s_v[$i],"; o+="\$(( _H$i )) "; done
  fi
  typeset -g "__CRYPTO_HASH_STREAM_ZIN${1}_${2}=${a}1" "__CRYPTO_HASH_STREAM_ZOUT${1}_${2}=${o% }"
}

# __crypto_hash_stream_update STATEVAR ARRAYVAR WORDS BLOCK NAME UNAME   see _stream
__crypto_hash_stream_update() {
  shlibs.isvarname "$1" || return 2
  data.array.isarray "$2" || return 2
  setopt localoptions noksharrays noshwordsplit
  local -a _s_v _m
  local _s_t _s_bv=__CRYPTO_HASH_${6}_BLOCK _s_zi=__CRYPTO_HASH_STREAM_ZIN${3}_${4} _s_zo=__CRYPTO_HASH_STREAM_ZOUT${3}_${4}
  local -i _s_w=$3 _s_bl=$4
  [[ -n ${(P)_s_zi} ]] || __crypto_hash_stream_zwords $_s_w $_s_bl
  __crypto_hash_state_zload "$1" $_s_w $_s_bl || return 2
  _m=("${(@)_s_v[_s_w + 2,-1]}" "${(@P)2}")
  local -i _s_total=$(( _s_v[_s_w + 1] + ${#_m} - (${#_s_v} - _s_w - 1) ))
  setopt ksharrays cprecedences
  [[ -n ${(P)_s_bv} ]] || __crypto_hash_${5}_gen
  local -i _o _n _t _x _X _Y _a _b _c _d _e _f _g _h _H0 _H1 _H2 _H3 _H4 _H5 _H6 _H7 \
           _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
  (( $_s_zi ))
  for ((_o = 0, _n = ${#_m[@]} / _s_bl * _s_bl; _o < _n; _o += _s_bl)); do (( $_s_bv )); done
  _s_t="${(e)${(P)_s_zo}} $(( _s_total ))"
  (( ${#_m[@]} == _n )) || _s_t="$_s_t ${${_m[@]:$_n}[*]}"
  : ${(P)1::=$_s_t}
}

# __crypto_hash_stream_final STATEVAR OUT WORDS BLOCK NAME UNAME PAD DIGEST   see _stream
__crypto_hash_stream_final() {
  shlibs.isvarname "$1" || return 2
  data.array.isarray "$2" || return 2
  setopt localoptions noksharrays noshwordsplit
  local -a _s_v _m
  # the digest leaves as whole words: for BLOCK 128 the first DIGEST/2 64-bit words, through the
  # text that writes _H0.. out unsplit (data.bytes.fromwords costs about 0.1 ms a word)
  local -i _s_w=$3 _s_bl=$4 _s_i _s_z _s_bits _s_dw=$(( $4 == 128 ? $8 / 2 : $8 )) _s_wb=$(( $4 == 128 ? 8 : 4 ))
  local _s_bv=__CRYPTO_HASH_${6}_BLOCK _s_zi=__CRYPTO_HASH_STREAM_ZIN${3}_${4} _s_zo=__CRYPTO_HASH_STREAM_ZOUT${_s_dw}_64
  [[ -n ${(P)_s_zi} ]] || __crypto_hash_stream_zwords $_s_w $_s_bl
  [[ -n ${(P)_s_zo} ]] || __crypto_hash_stream_zwords $_s_dw 64
  __crypto_hash_state_zload "$1" $_s_w $_s_bl || return 2
  _m=("${(@)_s_v[_s_w + 2,-1]}")
  if [[ $7 == le ]]; then
    (( _s_bits = _s_v[_s_w + 1] * 8, 1 ))
    _m+=(128)
    (( _s_z = (56 - ${#_m} % 64 + 64) % 64, 1 ))
    if (( _s_z > 0 )); then _m+=(${(s::)${(l:_s_z::0:)}}); fi
    for ((_s_i = 0; _s_i < 8; _s_i++)); do _m+=( $(( (_s_bits >> (8 * _s_i)) & 255 )) ); done
  else
    crypto.hash.md_pad _m $_s_bl $(( _s_bl / 8 )) "$_s_v[_s_w + 1]" || return 2
  fi
  setopt ksharrays cprecedences
  [[ -n ${(P)_s_bv} ]] || __crypto_hash_${5}_gen
  local -i _o _n _t _x _X _Y _a _b _c _d _e _f _g _h _H0 _H1 _H2 _H3 _H4 _H5 _H6 _H7 \
           _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
  (( $_s_zi ))
  for ((_o = 0, _n = ${#_m[@]}; _o < _n; _o += _s_bl)); do (( $_s_bv )); done
  data.bytes.fromwords $_s_wb "$2" "$7" ${=${(e)${(P)_s_zo}}} || return 2
  : ${(P)1::=}
}
