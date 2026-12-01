shlibs.import data.array.isarray

# See update.  zsh: the carry and the chunk in one array, the generated block expression of
# _blocks.zsh over its whole blocks (made on first use by __crypto_hash_sha1_gen), the rest back into
# the state.
shlibs.import crypto.hash.sha1._blocks crypto.hash.sha1._state

__crypto_hash_sha1_update() { # STATEVAR ARRAYVAR
  [[ $# -eq 2 ]] || return 2
  shlibs.isvarname "$1" || return 2
  data.array.isarray "$2" || return 2
  setopt localoptions noksharrays
  local -a _s_v _m
  local _s_t
  __crypto_hash_sha1_zload "$1" || return 2
  _m=("${(@)_s_v[7,-1]}" "${(@P)2}")
  local -i _s_total=$(( _s_v[6] + ${#_m} - (${#_s_v} - 6) ))
  setopt ksharrays cprecedences
  [[ -n $__CRYPTO_HASH_SHA1_BLOCK ]] || __crypto_hash_sha1_gen
  local -i _o _n _t _x _a _b _c _d _e _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
  local -i _H0=_s_v[0] _H1=_s_v[1] _H2=_s_v[2] _H3=_s_v[3] _H4=_s_v[4]
  for ((_o = 0, _n = ${#_m[@]} / 64 * 64; _o < _n; _o += 64)); do ((__CRYPTO_HASH_SHA1_BLOCK)); done
  _s_t="$(( _H0 )) $(( _H1 )) $(( _H2 )) $(( _H3 )) $(( _H4 )) $(( _s_total ))"
  (( ${#_m[@]} == _n )) || _s_t="$_s_t ${${_m[@]:$_n}[*]}"
  : ${(P)1::=$_s_t}
}
