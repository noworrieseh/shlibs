# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# See _blocks.  zsh: pure zsh, sharing the round constants of the default (sourced), but not its
# per-round expressions, for two reasons:
#   - zsh cannot read back an array element that holds -2^63 (the text "-9223372036854775808" is
#     "number truncated"), and a message word of 0x80 << 56 is exactly that.  So the state and the
#     sixteen message words are integer scalars (local -i _a.._h, _w0.._w15, _H0.._H7, declared by
#     crypto.hash._stream), which zsh never converts to text, and only bytes are kept in arrays.
#   - With scalars a round cannot index the words, so the whole compression of one 128-byte block
#     (loading the words, 80 rounds with the schedule kept in a circular buffer of 16, adding into
#     _H0.._H7) is generated once, on first use, as ONE arithmetic expression,
#     __CRYPTO_HASH_SHA384_BLOCK: the register moves disappear (each round renames a..h instead), the
#     constants are literals, and a block is one command.  It is cut into pieces by __crypto_zchunk
#     (util.zsh), because zsh evaluates only about 100 operands of a comma list in one expression.
# The expression relies on C precedence (c_precedences) and indexes _m from 0 (ksh_arrays).
# crypto.hash._stream (_stream.zsh) runs it over the carry and the new bytes.
shlibs.import crypto.util crypto._expr
shlibs.base

__CRYPTO_HASH_SHA384_BLOCK=

__crypto_hash_sha384_gen() {
  setopt localoptions ksharrays cprecedences noshwordsplit
  local -i i j
  local e r1 r2 r3 S0 S1 s0 s1 L REPLY A B C D E F G H W X Y
  local -a v=(_a _b _c _d _e _f _g _h)
  # templates (crypto._expr): the sigmas s0 of ${1} and s1 of ${2} (the schedule), S1 of ${1} and
  # S0 of ${2} (the round), and a big-endian word of the bytes ${1} .. ${8}
  __crypto_expr_rotr64 '${1}' 1 r1; __crypto_expr_rotr64 '${1}' 8 r2; __crypto_expr_shr64 '${1}' 7 r3
  s0="($r1^$r2^$r3)"
  __crypto_expr_rotr64 '${2}' 19 r1; __crypto_expr_rotr64 '${2}' 61 r2; __crypto_expr_shr64 '${2}' 6 r3
  s1="($r1^$r2^$r3)"
  __crypto_expr_rotr64 '${1}' 14 r1; __crypto_expr_rotr64 '${1}' 18 r2; __crypto_expr_rotr64 '${1}' 41 r3
  S1="($r1^$r2^$r3)"
  __crypto_expr_rotr64 '${2}' 28 r1; __crypto_expr_rotr64 '${2}' 34 r2; __crypto_expr_rotr64 '${2}' 39 r3
  S0="($r1^$r2^$r3)"
  __crypto_expr_load_be64 '${1}' '${2}' '${3}' '${4}' '${5}' '${6}' '${7}' '${8}' L
  e="_a=_H0,_b=_H1,_c=_H2,_d=_H3,_e=_H4,_f=_H5,_g=_H6,_h=_H7"
  for ((j = 0; j < 16; j++)); do
    set -- "_m[_o+$((8 * j))]" "_m[_o+$((8 * j + 1))]" "_m[_o+$((8 * j + 2))]" "_m[_o+$((8 * j + 3))]" \
      "_m[_o+$((8 * j + 4))]" "_m[_o+$((8 * j + 5))]" "_m[_o+$((8 * j + 6))]" "_m[_o+$((8 * j + 7))]"
    e+=",_w$j=${(e)L}"
  done
  for ((i = 0; i < 80; i++)); do
    # register r of the algorithm (a=0 .. h=7) is v[(r - i) mod 8] in round i
    A=${v[(8 - i % 8) % 8]} B=${v[(9 - i % 8) % 8]} C=${v[(10 - i % 8) % 8]} D=${v[(11 - i % 8) % 8]}
    E=${v[(12 - i % 8) % 8]} F=${v[(13 - i % 8) % 8]} G=${v[(14 - i % 8) % 8]} H=${v[(15 - i % 8) % 8]}
    W=_w$((i % 16))
    if ((i >= 16)); then
      # w[i] = s1(w[i-2]) + w[i-7] + s0(w[i-15]) + w[i-16], in place in the buffer of 16
      X=_w$(( (i + 1) % 16 )) Y=_w$(( (i + 14) % 16 ))
      set -- $X $Y
      e+=",$W+=_w$(( (i + 9) % 16 ))+${(e)s0}+${(e)s1}"
    fi
    # t = h + S1(e) + Ch(e,f,g) + K[i] + w[i];  d += t;  h = t + S0(a) + Maj(a,b,c)
    set -- $E $A
    e+=",_t=$H+($((__CRYPTO_HASH_SHA384_K[i])))+$W+($G^$E&($F^$G))+${(e)S1}"
    e+=",$D+=_t,$H=_t+($A&$B|$C&($A|$B))+${(e)S0}"
  done
  # 80 is a multiple of 8, so the names are back where they started
  # zsh evaluates at most about 100 operands of a comma list in one expression: cut it into pieces
  __crypto_zchunk "$e,_H0+=_a,_H1+=_b,_H2+=_c,_H3+=_d,_H4+=_e,_H5+=_f,_H6+=_g,_H7+=_h,1" __CRYPTO_HASH_SHA384_BLOCK
  __CRYPTO_HASH_SHA384_BLOCK=$REPLY
}
