
# See sha256 for the contract.  zsh: pure zsh, sharing the round constants of sha256.bash (sourced)
# but not its per-round expressions.  As in sha384.zsh, the compression of one 64-byte block
# (loading the sixteen words, 64 rounds with the schedule in a circular buffer of 16, adding into
# _H0.._H7) is generated once as ONE arithmetic expression over integer scalars,
# __CRYPTO_HASH_SHA256_BLOCK, so a block is one command: each round renames a..h instead of moving
# them, the constants are literals, and "local -i" keeps every value an integer (zsh never converts
# it to text and back).  It is cut into pieces of 64 operands (__crypto_zchunk, util.zsh), because
# zsh evaluates only about 100 operands of a comma list in one expression.  Words are kept masked
# to 32 bits and rotated by doubling them, as in sha256.bash.  About 1.6 times faster than running
# the per-round expressions of sha256.bash in zsh, and 2.5 times faster than bash.
# The expression relies on C precedence (c_precedences) and indexes _m from 0 (ksh_arrays).
. "${SHLIBS_LIB}/crypto/hash/sha256.bash"

__CRYPTO_HASH_SHA256_BLOCK=

__crypto_hash_sha256_init() {
  setopt localoptions ksharrays cprecedences
  local -i i j
  local e s M=$((0xffffffff)) A B C D E F G H W X Y
  local -a v=(_a _b _c _d _e _f _g _h)
  e="_a=_H0,_b=_H1,_c=_H2,_d=_H3,_e=_H4,_f=_H5,_g=_H6,_h=_H7"
  for ((j = 0; j < 16; j++)); do
    e+=",_w$j=_m[_o+$((4 * j))]<<24|_m[_o+$((4 * j + 1))]<<16|_m[_o+$((4 * j + 2))]<<8|_m[_o+$((4 * j + 3))]"
  done
  for ((i = 0; i < 64; i++)); do
    # register r of the algorithm (a=0 .. h=7) is v[(r - i) mod 8] in round i
    A=${v[(8 - i % 8) % 8]} B=${v[(9 - i % 8) % 8]} C=${v[(10 - i % 8) % 8]} D=${v[(11 - i % 8) % 8]}
    E=${v[(12 - i % 8) % 8]} F=${v[(13 - i % 8) % 8]} G=${v[(14 - i % 8) % 8]} H=${v[(15 - i % 8) % 8]}
    W=_w$((i % 16))
    if ((i >= 16)); then
      # w[i] = s1(w[i-2]) + w[i-7] + s0(w[i-15]) + w[i-16], in place in the buffer of 16;
      # rotations by doubling the word (see sha256.bash)
      X=_w$(( (i + 1) % 16 )) Y=_w$(( (i + 14) % 16 ))
      e+=",_X=$X|$X<<32,_Y=$Y|$Y<<32"
      e+=",$W=$W+_w$(( (i + 9) % 16 ))+((_X>>7^_X>>18)&$M^$X>>3)+((_Y>>17^_Y>>19)&$M^$Y>>10)&$M"
    fi
    # t = h + S1(e) + Ch(e,f,g) + K[i] + w[i];  d += t;  h = t + S0(a) + Maj(a,b,c)
    e+=",_X=$E|$E<<32,_t=$H+$((__CRYPTO_HASH_SHA256_K[i]))+$W+($G^$E&($F^$G))+((_X>>6^_X>>11^_X>>25)&$M)"
    e+=",$D=$D+_t&$M,_X=$A|$A<<32,$H=_t+($A&$B|$C&($A|$B))+((_X>>2^_X>>13^_X>>22)&$M)&$M"
  done
  e+=",_H0=_H0+_a&$M,_H1=_H1+_b&$M,_H2=_H2+_c&$M,_H3=_H3+_d&$M"
  e+=",_H4=_H4+_e&$M,_H5=_H5+_f&$M,_H6=_H6+_g&$M,_H7=_H7+_h&$M,1"
  local REPLY
  __crypto_zchunk "$e" __CRYPTO_HASH_SHA256_BLOCK
  __CRYPTO_HASH_SHA256_BLOCK=$REPLY
}

__crypto_hash_sha256() { # IN OUT
  [[ $# -eq 2 ]] || return 2
  setopt localoptions noksharrays    # until the input is copied: under ksh_arrays ${(P)1} is one element
  # every local starts with "_" so that none can shadow the caller's IN or OUT array
  local -a _m=("${(@P)1}") _r
  setopt ksharrays cprecedences
  [[ -n $__CRYPTO_HASH_SHA256_BLOCK ]] || __crypto_hash_sha256_init
  local -i _i _n _o _t _X _Y _a _b _c _d _e _f _g _h _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
  local -i _H0=0x6a09e667 _H1=0xbb67ae85 _H2=0x3c6ef372 _H3=0xa54ff53a _H4=0x510e527f _H5=0x9b05688c _H6=0x1f83d9ab _H7=0x5be0cd19
  local _x
  # padding: 0x80, zeros up to 8 bytes short of a block (one command), then the bit length as 64 bits
  _n=$(( ${#_m[@]} * 8 ))
  _t=$(( (55 - ${#_m[@]} % 64 + 64) % 64 ))
  _m+=(128 ${(s::)${(l:_t::0:)}})
  for ((_i = 56; _i >= 0; _i -= 8)); do _m+=($(( _n >> _i & 255 ))); done
  for ((_o = 0, _n = ${#_m[@]}; _o < _n; _o += 64)); do ((__CRYPTO_HASH_SHA256_BLOCK)); done
  for _x in _H0 _H1 _H2 _H3 _H4 _H5 _H6 _H7; do
    _r+=($(( $_x >> 24 )) $(( $_x >> 16 & 255 )) $(( $_x >> 8 & 255 )) $(( $_x & 255 )))
  done
  set -A "$2" "${_r[@]}"
}
