# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See gcmseal for the contract.  zsh: the pure code of gcmseal.bash.  The reduction table, the
# generator of the GHASH expressions (__crypto_aead_gcm_init), and the wrappers that only pass names
# on (__crypto_aead_gcm_crypt, __crypto_aead_gcm_decrypt, __crypto_aead_gcmseal) are shared by
# sourcing gcmseal.bash; __crypto_aead_gcm_core, which reads and builds the arrays, is written again
# for zsh:
#   - no namerefs: the inputs are copied with ${(@P)NAME} before ksh_arrays is set, the outputs
#     assigned with set -A;
#   - ksh_arrays and c_precedences, for the 0-based tables and C precedence of the expressions;
#   - "0+NAME" wherever an expression variable is not the last operand of a comma: zsh evaluates a
#     bare NAME there only after the rest of the command (see DESIGN.md);
#   - the padding of AAD and data to whole blocks is one expansion, ${(l:N::0:)}, split into digits;
#   - the GHASH multiplication (160 operands) is cut into pieces zsh can evaluate (__crypto_zchunk);
#   - the GHASH table is built in integer scalars (the template of gcmseal.bash with its array
#     elements renamed) and then copied into the arrays the multiplication indexes, with an entry of
#     -2^63, which zsh could not read back from an array, stored as an expression.
shlibs.base bash

functions[__crypto_aead_gcm_init_bash]=$functions[__crypto_aead_gcm_init]
__crypto_aead_gcm_init() {
  setopt localoptions ksharrays cprecedences
  __crypto_aead_gcm_init_bash
  # the table is built in scalars (_gc_mh[N] -> _gc_hN, _gc_ml[N] -> _gc_lN), see __crypto_aead_gcm_core
  setopt noksharrays extendedglob
  __CRYPTO_AEAD_GCM_TAB=${__CRYPTO_AEAD_GCM_TAB//(#b)_gc_mh\[([0-9]##)\]/_gc_h$match[1]}
  __CRYPTO_AEAD_GCM_TAB=${__CRYPTO_AEAD_GCM_TAB//(#b)_gc_ml\[([0-9]##)\]/_gc_l$match[1]}
  local REPLY
  __crypto_zchunk "$__CRYPTO_AEAD_GCM_TAB" __CRYPTO_AEAD_GCM_TAB; __CRYPTO_AEAD_GCM_TAB=$REPLY
  __crypto_zchunk "$__CRYPTO_AEAD_GCM_MUL" __CRYPTO_AEAD_GCM_MUL; __CRYPTO_AEAD_GCM_MUL=$REPLY
}

__crypto_aead_gcm_core() { # OPEN KEY IV AAD IN OUT TAG
  setopt localoptions noksharrays
  local _gc_open=$1
  # copies of the inputs, zero-padded to whole blocks (so OUT or TAG may be one of the inputs)
  local -a _gc_iv=("${(@P)3}") _gc_a=("${(@P)4}") _gc_d=("${(@P)5}") _gc_tg
  ((_gc_open)) && _gc_tg=("${(@P)7}")
  local -i _gc_alen=${#_gc_a} _gc_len=${#_gc_d} _gc_full _gc_k
  _gc_k=$(( (16 - _gc_alen % 16) % 16 )); _gc_a+=(${(s::)${(l:_gc_k::0:)}})
  _gc_k=$(( (16 - _gc_len % 16) % 16 )); _gc_d+=(${(s::)${(l:_gc_k::0:)}})
  setopt ksharrays cprecedences
  [[ -n $__CRYPTO_AEAD_GCM_MUL ]] || __crypto_aead_gcm_init
  local -a _ae_k _gc_mh _gc_ml _gc_o
  local -i _ae_x0 _ae_x1 _ae_x2 _ae_x3 _ae_y0 _ae_y1 _ae_y2 _ae_y3
  local -i _gc_zh _gc_zl _gc_xh _gc_xl _gc_t _gc_n _gc_i _gc_r _gc_j0 _gc_j1 _gc_j2 _gc_c
  local -i _gc_w0 _gc_w1 _gc_w2 _gc_w3
  local -i 10 _gc_h0 _gc_h1 _gc_h2 _gc_h3 _gc_h4 _gc_h5 _gc_h6 _gc_h7 _gc_h8 _gc_h9 _gc_h10 _gc_h11 _gc_h12 _gc_h13 _gc_h14 _gc_h15
  local -i 10 _gc_l0 _gc_l1 _gc_l2 _gc_l3 _gc_l4 _gc_l5 _gc_l6 _gc_l7 _gc_l8 _gc_l9 _gc_l10 _gc_l11 _gc_l12 _gc_l13 _gc_l14 _gc_l15

  __crypto_cipher_aes_expandw "$2" _ae_k

  # H = E(0), and its table; J0 = IV || 00000001 is the counter block for the tag, the data
  # blocks use counters 2, 3, ...
  ((_ae_x0 = _ae_x1 = _ae_x2 = _ae_x3 = 0, 0+__CRYPTO_CIPHER_AES_ENC, 0+__CRYPTO_AEAD_GCM_TAB,
    _gc_j0 = _gc_iv[0] << 24 | _gc_iv[1] << 16 | _gc_iv[2] << 8 | _gc_iv[3],
    _gc_j1 = _gc_iv[4] << 24 | _gc_iv[5] << 16 | _gc_iv[6] << 8 | _gc_iv[7],
    _gc_j2 = _gc_iv[8] << 24 | _gc_iv[9] << 16 | _gc_iv[10] << 8 | _gc_iv[11],
    _gc_c = 1, _gc_zh = _gc_zl = 0, 1))
  # the table, built in the scalars _gc_h0.._gc_h15, _gc_l0.._gc_l15, into the arrays the
  # multiplication indexes.  zsh cannot read back an array element that holds -2^63 ("number
  # truncated"), so an entry with that value (one key in about 2^60) is stored as an expression with
  # the same value (m.fix.wordfix).
  _gc_mh=($_gc_h0 $_gc_h1 $_gc_h2 $_gc_h3 $_gc_h4 $_gc_h5 $_gc_h6 $_gc_h7
          $_gc_h8 $_gc_h9 $_gc_h10 $_gc_h11 $_gc_h12 $_gc_h13 $_gc_h14 $_gc_h15)
  _gc_ml=($_gc_l0 $_gc_l1 $_gc_l2 $_gc_l3 $_gc_l4 $_gc_l5 $_gc_l6 $_gc_l7
          $_gc_l8 $_gc_l9 $_gc_l10 $_gc_l11 $_gc_l12 $_gc_l13 $_gc_l14 $_gc_l15)
  m.fix.wordfix _gc_mh
  m.fix.wordfix _gc_ml

  # GHASH over the additional data
  for ((_gc_i = 0; _gc_i < _gc_alen; _gc_i += 16)); do
    ((_gc_xh = _gc_zh ^ (_gc_a[_gc_i] << 56 | _gc_a[_gc_i+1] << 48 | _gc_a[_gc_i+2] << 40 | _gc_a[_gc_i+3] << 32 |
                         _gc_a[_gc_i+4] << 24 | _gc_a[_gc_i+5] << 16 | _gc_a[_gc_i+6] << 8 | _gc_a[_gc_i+7]),
      _gc_xl = _gc_zl ^ (_gc_a[_gc_i+8] << 56 | _gc_a[_gc_i+9] << 48 | _gc_a[_gc_i+10] << 40 | _gc_a[_gc_i+11] << 32 |
                         _gc_a[_gc_i+12] << 24 | _gc_a[_gc_i+13] << 16 | _gc_a[_gc_i+14] << 8 | _gc_a[_gc_i+15]),
      __CRYPTO_AEAD_GCM_MUL))
  done

  # Counter mode, and GHASH over the ciphertext.  w = the input block, x = the output block;
  # the ciphertext is x when encrypting and w when decrypting.
  local _gc_hash="_gc_xh=_gc_zh^(_ae_x0<<32|_ae_x1),_gc_xl=_gc_zl^(_ae_x2<<32|_ae_x3),__CRYPTO_AEAD_GCM_MUL"
  ((_gc_open)) && _gc_hash="_gc_xh=_gc_zh^(_gc_w0<<32|_gc_w1),_gc_xl=_gc_zl^(_gc_w2<<32|_gc_w3),__CRYPTO_AEAD_GCM_MUL"
  local _gc_crypt="_gc_w0=_gc_d[_gc_i]<<24|_gc_d[_gc_i+1]<<16|_gc_d[_gc_i+2]<<8|_gc_d[_gc_i+3],\
_gc_w1=_gc_d[_gc_i+4]<<24|_gc_d[_gc_i+5]<<16|_gc_d[_gc_i+6]<<8|_gc_d[_gc_i+7],\
_gc_w2=_gc_d[_gc_i+8]<<24|_gc_d[_gc_i+9]<<16|_gc_d[_gc_i+10]<<8|_gc_d[_gc_i+11],\
_gc_w3=_gc_d[_gc_i+12]<<24|_gc_d[_gc_i+13]<<16|_gc_d[_gc_i+14]<<8|_gc_d[_gc_i+15],\
_ae_x0=_gc_j0,_ae_x1=_gc_j1,_ae_x2=_gc_j2,_ae_x3=++_gc_c&$((0xffffffff)),0+__CRYPTO_CIPHER_AES_ENC,\
_ae_x0^=_gc_w0,_ae_x1^=_gc_w1,_ae_x2^=_gc_w2,_ae_x3^=_gc_w3"

  ((_gc_r = _gc_len % 16, _gc_full = _gc_len - _gc_r, 1))
  for ((_gc_i = 0; _gc_i < _gc_full; _gc_i += 16)); do
    ((0+_gc_crypt, _gc_hash))
    _gc_o+=($((_ae_x0 >> 24)) $((_ae_x0 >> 16 & 255)) $((_ae_x0 >> 8 & 255)) $((_ae_x0 & 255))
            $((_ae_x1 >> 24)) $((_ae_x1 >> 16 & 255)) $((_ae_x1 >> 8 & 255)) $((_ae_x1 & 255))
            $((_ae_x2 >> 24)) $((_ae_x2 >> 16 & 255)) $((_ae_x2 >> 8 & 255)) $((_ae_x2 & 255))
            $((_ae_x3 >> 24)) $((_ae_x3 >> 16 & 255)) $((_ae_x3 >> 8 & 255)) $((_ae_x3 & 255)))
  done
  if ((_gc_r)); then
    # the last, short block: the output past its _gc_r bytes is zeroed before it is hashed
    # (the input is already zero there), and cut off below
    ((0+_gc_crypt,
      _ae_x0 &= _gc_r >= 4 ? -1 : -1 << 32 - 8 * _gc_r,
      _ae_x1 &= _gc_r >= 8 ? -1 : _gc_r <= 4 ? 0 : -1 << 64 - 8 * _gc_r,
      _ae_x2 &= _gc_r >= 12 ? -1 : _gc_r <= 8 ? 0 : -1 << 96 - 8 * _gc_r,
      _ae_x3 &= _gc_r <= 12 ? 0 : -1 << 128 - 8 * _gc_r,
      _gc_hash))
    _gc_o+=($((_ae_x0 >> 24 & 255)) $((_ae_x0 >> 16 & 255)) $((_ae_x0 >> 8 & 255)) $((_ae_x0 & 255))
            $((_ae_x1 >> 24 & 255)) $((_ae_x1 >> 16 & 255)) $((_ae_x1 >> 8 & 255)) $((_ae_x1 & 255))
            $((_ae_x2 >> 24 & 255)) $((_ae_x2 >> 16 & 255)) $((_ae_x2 >> 8 & 255)) $((_ae_x2 & 255))
            $((_ae_x3 >> 24 & 255)) $((_ae_x3 >> 16 & 255)) $((_ae_x3 >> 8 & 255)) $((_ae_x3 & 255)))
  fi
  set -A "$6" "${_gc_o[@]:0:$_gc_len}"

  # the length block (bit lengths of AAD and ciphertext), then tag = GHASH ^ E(J0)
  ((_gc_xh = _gc_zh ^ _gc_alen * 8, _gc_xl = _gc_zl ^ _gc_len * 8, 0+__CRYPTO_AEAD_GCM_MUL,
    _ae_x0 = _gc_j0, _ae_x1 = _gc_j1, _ae_x2 = _gc_j2, _ae_x3 = 1, 0+__CRYPTO_CIPHER_AES_ENC,
    _ae_x0 ^= _gc_zh >> 32 & 0xffffffff, _ae_x1 ^= _gc_zh & 0xffffffff,
    _ae_x2 ^= _gc_zl >> 32 & 0xffffffff, _ae_x3 ^= _gc_zl & 0xffffffff, 1))
  local -a _gc_t16=(
    $((_ae_x0 >> 24)) $((_ae_x0 >> 16 & 255)) $((_ae_x0 >> 8 & 255)) $((_ae_x0 & 255))
    $((_ae_x1 >> 24)) $((_ae_x1 >> 16 & 255)) $((_ae_x1 >> 8 & 255)) $((_ae_x1 & 255))
    $((_ae_x2 >> 24)) $((_ae_x2 >> 16 & 255)) $((_ae_x2 >> 8 & 255)) $((_ae_x2 & 255))
    $((_ae_x3 >> 24)) $((_ae_x3 >> 16 & 255)) $((_ae_x3 >> 8 & 255)) $((_ae_x3 & 255))
  )
  if ((_gc_open)); then
    data.bytes.eq_fast _gc_t16 _gc_tg
  else
    set -A "$7" "${_gc_t16[@]}"
  fi
}
