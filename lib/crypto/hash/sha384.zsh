
# See sha384 for the contract.  zsh: pure zsh, sharing the round constants of sha384.bash (sourced),
# but not its per-round expressions, for two reasons:
#   - zsh cannot read back an array element that holds -2^63 (the text "-9223372036854775808" is
#     "number truncated"), and a message word of 0x80 << 56 is exactly that.  So the state and the
#     sixteen message words are integer scalars (local -i _a.._h, _w0.._w15, _H0.._H7), which zsh
#     never converts to text, and only bytes are kept in arrays.
#   - With scalars a round cannot index the words, so the whole compression of one 128-byte block
#     (loading the words, 80 rounds with the schedule kept in a circular buffer of 16, adding into
#     _H0.._H7) is generated once, as ONE arithmetic expression, __CRYPTO_HASH_SHA384_BLOCK: the
#     register moves disappear (each round renames a..h instead), the constants are literals, and a
#     block is one command.
# The expression relies on C precedence (c_precedences) and indexes _m from 0 (ksh_arrays).
. "${SHLIBS_LIB}/crypto/hash/sha384.bash"

__CRYPTO_HASH_SHA384_BLOCK=

# __crypto_hash_sha384_rotr X N   text of rotr(X,N); __crypto_hash_sha384_shr X N   text of X>>N
__crypto_hash_sha384_rotr() { REPLY="($1>>$2&$(( (1 << (64 - $2)) - 1 ))|$1<<$((64 - $2)))"; }
__crypto_hash_sha384_shr() { REPLY="($1>>$2&$(( (1 << (64 - $2)) - 1 )))"; }

__crypto_hash_sha384_init() {
  setopt localoptions ksharrays cprecedences
  local -i i j r
  local e s REPLY A B C D E F G H W X Y
  local -a v=(_a _b _c _d _e _f _g _h) R
  e="_a=_H0,_b=_H1,_c=_H2,_d=_H3,_e=_H4,_f=_H5,_g=_H6,_h=_H7"
  for ((j = 0; j < 16; j++)); do
    s="_w$j=_m[_o+$((8 * j))]<<56"
    for ((r = 1; r < 8; r++)); do s+="|_m[_o+$((8 * j + r))]<<$((56 - 8 * r))"; done
    e+=",$s"
  done
  for ((i = 0; i < 80; i++)); do
    # register r of the algorithm (a=0 .. h=7) is v[(r - i) mod 8] in round i
    A=${v[(8 - i % 8) % 8]} B=${v[(9 - i % 8) % 8]} C=${v[(10 - i % 8) % 8]} D=${v[(11 - i % 8) % 8]}
    E=${v[(12 - i % 8) % 8]} F=${v[(13 - i % 8) % 8]} G=${v[(14 - i % 8) % 8]} H=${v[(15 - i % 8) % 8]}
    W=_w$((i % 16))
    if ((i >= 16)); then
      # w[i] = s1(w[i-2]) + w[i-7] + s0(w[i-15]) + w[i-16], in place in the buffer of 16
      X=_w$(( (i + 1) % 16 )) Y=_w$(( (i + 14) % 16 ))
      s="$W+=_w$(( (i + 9) % 16 ))"
      __crypto_hash_sha384_rotr $X 1; s+="+($REPLY"; __crypto_hash_sha384_rotr $X 8; s+="^$REPLY"
      __crypto_hash_sha384_shr $X 7; s+="^$REPLY)"
      __crypto_hash_sha384_rotr $Y 19; s+="+($REPLY"; __crypto_hash_sha384_rotr $Y 61; s+="^$REPLY"
      __crypto_hash_sha384_shr $Y 6; s+="^$REPLY)"
      e+=",$s"
    fi
    # t = h + S1(e) + Ch(e,f,g) + K[i] + w[i];  d += t;  h = t + S0(a) + Maj(a,b,c)
    s="_t=$H+($((__CRYPTO_HASH_SHA384_K[i])))+$W+($G^$E&($F^$G))"
    __crypto_hash_sha384_rotr $E 14; s+="+($REPLY"; __crypto_hash_sha384_rotr $E 18; s+="^$REPLY"
    __crypto_hash_sha384_rotr $E 41; s+="^$REPLY)"
    s+=",$D+=_t,$H=_t+($A&$B|$C&($A|$B))"
    __crypto_hash_sha384_rotr $A 28; s+="+($REPLY"; __crypto_hash_sha384_rotr $A 34; s+="^$REPLY"
    __crypto_hash_sha384_rotr $A 39; s+="^$REPLY)"
    e+=",$s"
  done
  # 80 is a multiple of 8, so the names are back where they started
  # zsh evaluates at most about 100 operands of a comma list in one expression: cut it into pieces
  __crypto_zchunk "$e,_H0+=_a,_H1+=_b,_H2+=_c,_H3+=_d,_H4+=_e,_H5+=_f,_H6+=_g,_H7+=_h,1" __CRYPTO_HASH_SHA384_BLOCK
  __CRYPTO_HASH_SHA384_BLOCK=$REPLY
}

__crypto_hash_sha384() { # IN OUT
  [[ $# -eq 2 ]] || return 2
  setopt localoptions noksharrays    # until the input is copied: under ksh_arrays ${(P)1} is one element
  # every local starts with "_" so that none can shadow the caller's IN or OUT array
  local -a _m=("${(@P)1}") _r
  setopt ksharrays cprecedences
  [[ -n $__CRYPTO_HASH_SHA384_BLOCK ]] || __crypto_hash_sha384_init
  local -i _i _n _o _t _a _b _c _d _e _f _g _h _w0 _w1 _w2 _w3 _w4 _w5 _w6 _w7 _w8 _w9 _w10 _w11 _w12 _w13 _w14 _w15
  # the initial hash value from sha384.bash (math.int64hex, once); ksh_arrays: from index 0
  local -i _H0=${__CRYPTO_HASH_SHA384_IV[0]} _H1=${__CRYPTO_HASH_SHA384_IV[1]} _H2=${__CRYPTO_HASH_SHA384_IV[2]}
  local -i _H3=${__CRYPTO_HASH_SHA384_IV[3]} _H4=${__CRYPTO_HASH_SHA384_IV[4]} _H5=${__CRYPTO_HASH_SHA384_IV[5]}
  local -i _H6=${__CRYPTO_HASH_SHA384_IV[6]} _H7=${__CRYPTO_HASH_SHA384_IV[7]}
  local _x
  # padding: 0x80, zeros up to 16 bytes short of a block, then the bit length as 128 bits (its
  # top 64 bits are always zero here); the zeros are one command
  _n=$(( ${#_m[@]} * 8 ))
  _t=$(( (111 - ${#_m[@]} % 128 + 128) % 128 + 8 ))
  _m+=(128 ${(s::)${(l:_t::0:)}})
  for ((_i = 56; _i >= 0; _i -= 8)); do _m+=($(( _n >> _i & 255 ))); done

  for ((_o = 0, _n = ${#_m[@]}; _o < _n; _o += 128)); do ((__CRYPTO_HASH_SHA384_BLOCK)); done
  for _x in _H0 _H1 _H2 _H3 _H4 _H5; do
    for ((_i = 56; _i >= 0; _i -= 8)); do _r+=($(( $_x >> _i & 255 ))); done
  done
  set -A "$2" "${_r[@]}"
}
