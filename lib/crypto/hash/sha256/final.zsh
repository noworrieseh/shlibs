shlibs.import data.array.isarray

# See final.  zsh: the carry padded with the whole length (crypto.hash.md_pad), then sha256.zsh's
# generated block expression over the last one or two blocks.
shlibs.import crypto.hash.sha256._blocks crypto.hash.sha256._state crypto.hash.md_pad data.bytes.fromwords

__crypto_hash_sha256_final() { # STATEVAR OUT
  data.array.isarray "$2" || return 2   # a data.array made by data.array.global or data.array.local
  [[ $# -eq 2 ]] || return 2
  shlibs.isvarname "$1" || return 2
  shlibs.isvarname "$2" || return 2
  setopt localoptions noksharrays
  local -a _s_v _m
  __crypto_hash_sha256_zload "$1" || return 2
  _m=("${(@)_s_v[10,-1]}")
  crypto.hash.md_pad _m 64 8 "$_s_v[9]" || return 2
  setopt ksharrays cprecedences
  [[ -n $__CRYPTO_HASH_SHA256_BLOCK ]] || __crypto_hash_sha256_gen
  local -i _o _n _t _X _Y _a _b _c _d _e _f _g _h _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
  local -i _H0=_s_v[0] _H1=_s_v[1] _H2=_s_v[2] _H3=_s_v[3] _H4=_s_v[4] _H5=_s_v[5] _H6=_s_v[6] _H7=_s_v[7]
  for ((_o = 0, _n = ${#_m[@]}; _o < _n; _o += 64)); do ((__CRYPTO_HASH_SHA256_BLOCK)); done
  data.bytes.fromwords 4 "$2" be "$(( _H0 ))" "$(( _H1 ))" "$(( _H2 ))" "$(( _H3 ))" "$(( _H4 ))" "$(( _H5 ))" "$(( _H6 ))" "$(( _H7 ))" || return 2
  : ${(P)1::=}
}
