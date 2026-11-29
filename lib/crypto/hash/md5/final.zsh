shlibs.import data.array.isarray

# See final.  zsh: the carry padded in a native array (the bit length little-endian), then md5.zsh's
# generated block expression over the last one or two blocks.
shlibs.import crypto.hash.md5._blocks crypto.hash.md5._state data.bytes.fromwords

__crypto_hash_md5_final() { # STATEVAR OUT
  data.array.isarray "$2" || return 2
  [[ $# -eq 2 ]] || return 2
  shlibs.isvarname "$1" || return 2
  shlibs.isvarname "$2" || return 2
  setopt localoptions noksharrays
  local -a _s_v _m
  __crypto_hash_md5_zload "$1" || return 2
  _m=("${(@)_s_v[6,-1]}")
  local -i _s_bits=_s_v[5]*8 _z _i
  _m+=(128)
  (( _z = (56 - ${#_m} % 64 + 64) % 64, 1 ))
  if (( _z > 0 )); then _m+=(${(s::)${(l:_z::0:)}}); fi
  for ((_i = 0; _i < 8; _i++)); do _m+=( $(( (_s_bits >> (8 * _i)) & 255 )) ); done
  setopt ksharrays cprecedences
  [[ -n $__CRYPTO_HASH_MD5_BLOCK ]] || __crypto_hash_md5_gen
  local -i _o _n _t _H0=_s_v[0] _H1=_s_v[1] _H2=_s_v[2] _H3=_s_v[3] \
           _a _b _c _d _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
  for ((_o = 0, _n = ${#_m[@]}; _o < _n; _o += 64)); do ((__CRYPTO_HASH_MD5_BLOCK)); done
  data.bytes.fromwords 4 "$2" le "$(( _H0 ))" "$(( _H1 ))" "$(( _H2 ))" "$(( _H3 ))" || return 2
  : ${(P)1::=}
}
