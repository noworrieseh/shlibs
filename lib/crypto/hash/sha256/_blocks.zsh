# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# See _blocks.  zsh: pure zsh, sharing the round constants of the default (sourced) but not its
# per-round expressions.  As in sha384.zsh, the compression of one 64-byte block (loading the
# sixteen words, 64 rounds with the schedule in a circular buffer of 16, adding into _H0.._H7) is
# generated once as ONE arithmetic expression over integer scalars, __CRYPTO_HASH_SHA256_BLOCK, so
# a block is one command: each round renames a..h instead of moving them, the constants are
# literals, and "local -i" keeps every value an integer (zsh never converts it to text and
# back).  It is cut into pieces of 64 operands (__crypto_zchunk, util.zsh), because zsh evaluates
# only about 100 operands of a comma list in one expression.  Words are kept masked to 32 bits and
# rotated by doubling them, as in sha256.bash.  About 1.6 times faster than running the per-round
# expressions of sha256.bash in zsh, and 2.5 times faster than bash.  The expression relies on C
# precedence (c_precedences) and indexes _m from 0 (ksh_arrays).  It is generated on first use by
# __crypto_hash_sha256_gen (named _init before crypto.hash.sha256.init existed, whose function
# name it would have taken).  crypto.hash._stream (_stream.zsh) runs it over the carry and the new
# bytes.
shlibs.import crypto.util crypto._expr
shlibs.base

__CRYPTO_HASH_SHA256_BLOCK=

__crypto_hash_sha256_gen() {
  setopt localoptions ksharrays cprecedences noshwordsplit
  local -i i j
  local e M=$((0xffffffff)) A B C D E F G H W X Y L D1 D2 s0 s1 S0 S1
  local -a v=(_a _b _c _d _e _f _g _h)
  # crypto._expr: the rotations of the sigmas, on the doubled words _X and _Y; templates: ${1} and
  # ${2} doubled, and a big-endian word of the bytes ${1} .. ${4}
  __crypto_expr_rotr32x2 _X 7 18 s0; __crypto_expr_rotr32x2 _Y 17 19 s1
  __crypto_expr_rotr32x3 _X 6 11 25 S1; __crypto_expr_rotr32x3 _X 2 13 22 S0
  __crypto_expr_dup32 '${1}' D1; __crypto_expr_dup32 '${2}' D2
  __crypto_expr_load_be32 '${1}' '${2}' '${3}' '${4}' L
  e="_a=_H0,_b=_H1,_c=_H2,_d=_H3,_e=_H4,_f=_H5,_g=_H6,_h=_H7"
  for ((j = 0; j < 16; j++)); do
    set -- "_m[_o+$((4 * j))]" "_m[_o+$((4 * j + 1))]" "_m[_o+$((4 * j + 2))]" "_m[_o+$((4 * j + 3))]"
    e+=",_w$j=${(e)L}"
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
      set -- $X $Y
      e+=",_X=${(e)D1},_Y=${(e)D2}"
      e+=",$W=$W+_w$(( (i + 9) % 16 ))+($s0^$X>>3)+($s1^$Y>>10)&$M"
    fi
    # t = h + S1(e) + Ch(e,f,g) + K[i] + w[i];  d += t;  h = t + S0(a) + Maj(a,b,c)
    set -- $E $A
    e+=",_X=${(e)D1},_t=$H+$((__CRYPTO_HASH_SHA256_K[i]))+$W+($G^$E&($F^$G))+$S1"
    e+=",$D=$D+_t&$M,_X=${(e)D2},$H=_t+($A&$B|$C&($A|$B))+$S0&$M"
  done
  e+=",_H0=_H0+_a&$M,_H1=_H1+_b&$M,_H2=_H2+_c&$M,_H3=_H3+_d&$M"
  e+=",_H4=_H4+_e&$M,_H5=_H5+_f&$M,_H6=_H6+_g&$M,_H7=_H7+_h&$M,1"
  local REPLY
  __crypto_zchunk "$e" __CRYPTO_HASH_SHA256_BLOCK
  __CRYPTO_HASH_SHA256_BLOCK=$REPLY
}
