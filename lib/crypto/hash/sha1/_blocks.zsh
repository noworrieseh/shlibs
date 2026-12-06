# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# See _blocks.  zsh: pure zsh, sharing the round constants of the default (sourced) but not its
# per-round expressions.  As in sha256 and md5, the compression of one 64-byte block (loading the
# sixteen big-endian words, 80 rounds with the schedule in a circular buffer of 16, adding into
# _H0.._H4) is generated once as ONE arithmetic expression over integer scalars,
# __CRYPTO_HASH_SHA1_BLOCK, so a block is one command: each round renames a..e instead of moving
# them (the new "a" goes over the name that held "e", "b" is rotated in place), the constants are
# literals, and "local -i" keeps every value an integer (zsh never converts it to text and back).
# It is cut into pieces of 64 operands (__crypto_zchunk, util.zsh), because zsh evaluates only about
# 100 operands of a comma list in one expression.  Words are kept masked to 32 bits; the rotate of
# "a" by 5 is not masked, since its bits above 31 cannot reach the low 32 bits of the sum it joins.
# The expression relies on C precedence (cprecedences) and indexes _m from 0 (ksharrays).  It is
# generated on first use by __crypto_hash_sha1_gen.  crypto.hash._stream (_stream.zsh) runs it over
# the carry and the new bytes.
shlibs.import crypto.util crypto._expr
shlibs.base

__CRYPTO_HASH_SHA1_BLOCK=

__crypto_hash_sha1_gen() {
  setopt localoptions ksharrays cprecedences noshwordsplit
  local -i i j
  local e F M=$((0xffffffff)) A B C D E W X Y Z L R1 R5 R30
  local -a v=(_a _b _c _d _e)
  # crypto._expr: rotl1 of _x (the schedule); templates: rotl5 of ${1}, unmasked, rotl30 of ${2},
  # and a big-endian word of the bytes ${1} .. ${4}
  __crypto_expr_rotl32 _x 1 R1
  __crypto_expr_rotl32_raw '${1}' 5 R5
  __crypto_expr_rotl32 '${2}' 30 R30
  __crypto_expr_load_be32 '${1}' '${2}' '${3}' '${4}' L
  e="_a=_H0,_b=_H1,_c=_H2,_d=_H3,_e=_H4"
  for ((j = 0; j < 16; j++)); do
    set -- "_m[_o+$((4 * j))]" "_m[_o+$((4 * j + 1))]" "_m[_o+$((4 * j + 2))]" "_m[_o+$((4 * j + 3))]"
    e+=",_w$j=${(e)L}"
  done
  for ((i = 0; i < 80; i++)); do
    # register r of the algorithm (a=0 .. e=4) is v[(r - i) mod 5] in round i
    A=${v[(5 - i % 5) % 5]} B=${v[(6 - i % 5) % 5]} C=${v[(7 - i % 5) % 5]} D=${v[(8 - i % 5) % 5]}
    E=${v[(9 - i % 5) % 5]}
    W=_w$((i % 16))
    if ((i >= 16)); then
      # w[i] = rotl1(w[i-3] ^ w[i-8] ^ w[i-14] ^ w[i-16]), in place in the buffer of 16
      X=_w$(( (i + 13) % 16 )) Y=_w$(( (i + 8) % 16 )) Z=_w$(( (i + 2) % 16 ))
      e+=",_x=$X^$Y^$Z^$W,$W=$R1"
    fi
    if ((i < 20)); then F="$D^$B&($C^$D)"
    elif ((i < 40 || i >= 60)); then F="$B^$C^$D"
    else F="$B&$C|$D&($B|$C)"
    fi
    # e' = rotl5(a) + f(b,c,d) + e + K + w[i], in the name of e (the new "a");  b = rotl30(b).
    # The constant is expanded in decimal (see md5/_blocks.zsh on hex literals).
    set -- $A $B
    e+=",$E=${(e)R5}+($F)+$E+$((__CRYPTO_HASH_SHA1_K[i / 20]))+$W&$M"
    e+=",$B=${(e)R30}"
  done
  e+=",_H0=_H0+_a&$M,_H1=_H1+_b&$M,_H2=_H2+_c&$M,_H3=_H3+_d&$M,_H4=_H4+_e&$M,1"
  local REPLY
  __crypto_zchunk "$e" __CRYPTO_HASH_SHA1_BLOCK
  __CRYPTO_HASH_SHA1_BLOCK=$REPLY
}
