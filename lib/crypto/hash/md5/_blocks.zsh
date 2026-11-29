# See _blocks.  zsh: pure zsh, sharing the round constants, word-index and rotation tables of the
# default (sourced) but not its per-round expression.  The compression of one 64-byte block (loading
# the sixteen little-endian words, all 64 rounds, adding into _H0.._H3) is generated once as ONE
# arithmetic expression, __CRYPTO_HASH_MD5_BLOCK, over integer scalars.  It is cut into pieces by
# __crypto_zchunk (util.zsh), because zsh evaluates only about 100 operands of a comma list in one
# expression.  The expression relies on C precedence (cprecedences) and indexes _m from 0
# (ksharrays); it is generated on first use by __crypto_hash_md5_gen.  update.zsh and final.zsh run
# it over the carry and the new bytes.
shlibs.import crypto.util
. "${SHLIBS_LIB}/crypto/hash/md5/_blocks"

__CRYPTO_HASH_MD5_BLOCK=

__crypto_hash_md5_gen() {
  setopt localoptions ksharrays cprecedences
  local -i i k
  local -i M=$((0xffffffff))
  local e F s g
  e="_a=_H0,_b=_H1,_c=_H2,_d=_H3"
  for ((i = 0; i < 16; i++)); do
    e+=",_w$i=_m[_o+$((4 * i))]|(_m[_o+$((4 * i + 1))]<<8)|(_m[_o+$((4 * i + 2))]<<16)|(_m[_o+$((4 * i + 3))]<<24)"
  done
  for ((i = 0; i < 64; i++)); do
    if ((i < 16)); then F='(_b&_c)|((~_b)&_d)'
    elif ((i < 32)); then F='(_d&_b)|((~_d)&_c)'
    elif ((i < 48)); then F='_b^_c^_d'
    else F='_c^(_b|(~_d))'
    fi
    # Arithmetic expansion keeps the constant decimal: a zsh integer assigned a hex literal prints
    # as "16#...", which would then leak into the state text the next update has to validate.
    k=$(( ${__CRYPTO_HASH_MD5_K[i]} )) g=${__CRYPTO_HASH_MD5_G[i]} s=${__CRYPTO_HASH_MD5_S[i]}
    e+=",_t=(_a+($F)+$k+_w$g)&$M"
    e+=",_t=((_t<<$s)|(_t>>(32-$s)))&$M"
    e+=",_a=_d,_d=_c,_c=_b,_b=(_b+_t)&$M"
  done
  e+=",_H0=(_H0+_a)&$M,_H1=(_H1+_b)&$M,_H2=(_H2+_c)&$M,_H3=(_H3+_d)&$M,1"
  local REPLY
  __crypto_zchunk "$e" __CRYPTO_HASH_MD5_BLOCK
  __CRYPTO_HASH_MD5_BLOCK=$REPLY
}
