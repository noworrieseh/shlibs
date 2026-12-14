# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See gcmseal for the contract.  bash 4.3+: pure bash (no external tools); byte arrays are passed by
# name (namerefs).  First taken from bashcurl's bash_crypto.sh, then rewritten for speed.
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

shlibs.import crypto.util crypto.cipher.aes data.bytes.eq_fast m.fix.wordfix

# ---------------------------------------------------------------------------
# AES-128-GCM
# ---------------------------------------------------------------------------
#
# Performance design (see DESIGN.md):
#
# - A 128-bit GHASH value is two 64-bit integers (high, low); the counter block and the data are
#   32-bit words.  Bytes are only touched when loading the input and storing the output.
# - GHASH multiplies by the hash key H with a 4-bit table (Shoup's method): sixteen multiples of H
#   are built per key (one command), then a multiplication is 32 table steps instead of 128 bit
#   steps.  All 32 steps are one arithmetic expression, __CRYPTO_AEAD_GCM_MUL, generated once.
# - AES is the inline expression __CRYPTO_CIPHER_AES_ENC of aes.bash.  One 16-byte block therefore costs
#   two commands: (load, encrypt the counter, xor, hash) and (append sixteen bytes).
# - Right shifts are masked because ">>" is an arithmetic shift, and every expression ends in ",1"
#   so its status is 0 under set -e.
#
# Not constant time (see DESIGN.md).  The tag comparison does not exit early.

# Reduction constants for shifting a GHASH value right by four bits: entry n is the fold of the
# four bits n that fall off the low end, already moved to the top of the high word.
__CRYPTO_AEAD_GCM_R=(
  $((0x0000 << 48)) $((0x1c20 << 48)) $((0x3840 << 48)) $((0x2460 << 48))
  $((0x7080 << 48)) $((0x6ca0 << 48)) $((0x48c0 << 48)) $((0x54e0 << 48))
  $((0xe100 << 48)) $((0xfd20 << 48)) $((0xd940 << 48)) $((0xc560 << 48))
  $((0x9180 << 48)) $((0x8da0 << 48)) $((0xa9c0 << 48)) $((0xb5e0 << 48))
)
__CRYPTO_AEAD_GCM_TAB=    # expression: the table (_gc_mh[], _gc_ml[]) from H in _ae_x0.._ae_x3
__CRYPTO_AEAD_GCM_MUL=    # expression: (_gc_zh,_gc_zl) = (_gc_xh,_gc_xl) * H

__crypto_aead_gcm_init() {
  __crypto_cipher_aes_ttable_init
  local i j e m60=$(( (1 << 60) - 1 )) m63=$(( (1 << 63) - 1 ))

  # Table entry n is n (as a 4-bit polynomial, bit 8 = x^0) times H: entry 8 is H, entries 4, 2, 1
  # are H times x, x^2, x^3 (a right shift, folding the dropped bit back with 0xe1 at the top), and
  # the others are xors of those.
  e="_gc_mh[0]=_gc_ml[0]=0,_gc_mh[8]=_gc_zh=_ae_x0<<32|_ae_x1,_gc_ml[8]=_gc_zl=_ae_x2<<32|_ae_x3"
  for i in 4 2 1; do
    e+=",_gc_t=_gc_zl&1,_gc_zl=_gc_zl>>1&$m63|_gc_zh<<63,_gc_zh=_gc_zh>>1&$m63^_gc_t*$((0xe1 << 56))"
    e+=",_gc_mh[$i]=_gc_zh,_gc_ml[$i]=_gc_zl"
  done
  for i in 2 4 8; do
    for ((j = 1; j < i; j++)); do
      e+=",_gc_mh[$((i + j))]=_gc_mh[$i]^_gc_mh[$j],_gc_ml[$((i + j))]=_gc_ml[$i]^_gc_ml[$j]"
    done
  done
  __CRYPTO_AEAD_GCM_TAB=$e,1

  # Z = X * H: for each 4 bits n of X, from the low end: Z = (Z >> 4, reduced) ^ table[n].
  e="_gc_zh=_gc_zl=0"
  for j in _gc_xl _gc_xh; do
    for ((i = 0; i < 64; i += 4)); do
      e+=",_gc_t=_gc_zl&15,_gc_zl=_gc_zl>>4&$m60|_gc_zh<<60,_gc_n=$j>>$i&15"
      e+=",_gc_zh=_gc_zh>>4&$m60^__CRYPTO_AEAD_GCM_R[_gc_t]^_gc_mh[_gc_n],_gc_zl^=_gc_ml[_gc_n]"
    done
  done
  __CRYPTO_AEAD_GCM_MUL=$e,1
}

# __crypto_aead_gcm_core OPEN KEY IV AAD IN OUT TAG
#   OPEN 0: encrypt IN to OUT and store the tag in TAG (status 0).
#   OPEN 1: decrypt IN to OUT and compare with the tag in TAG (status 1 when it differs; OUT is
#           set either way, as before).
# IV is 12 bytes.
__crypto_aead_gcm_core() {
  [[ -n $__CRYPTO_AEAD_GCM_MUL ]] || __crypto_aead_gcm_init
  local _gc_open=$1
  local -n _gc_key=$2 _gc_iv=$3 _gc_aad=$4 _gc_in=$5 _gc_out=$6 _gc_tag=$7
  local -a _ae_k _gc_mh=() _gc_ml=() _gc_o=() _gc_pad=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  local -i _ae_x0 _ae_x1 _ae_x2 _ae_x3 _ae_y0 _ae_y1 _ae_y2 _ae_y3
  local -i _gc_zh _gc_zl _gc_xh _gc_xl _gc_t _gc_n _gc_i _gc_r _gc_j0 _gc_j1 _gc_j2 _gc_c
  local -i _gc_w0 _gc_w1 _gc_w2 _gc_w3
  local -i _gc_alen=${#_gc_aad[@]} _gc_len=${#_gc_in[@]} _gc_full

  # copies of the inputs, zero-padded to whole blocks (so OUT or TAG may be one of the inputs)
  local -a _gc_a=("${_gc_aad[@]}" "${_gc_pad[@]:0:(16 - _gc_alen % 16) % 16}")
  local -a _gc_d=("${_gc_in[@]}" "${_gc_pad[@]:0:(16 - _gc_len % 16) % 16}")
  local -a _gc_tg=()
  ((_gc_open)) && _gc_tg=("${_gc_tag[@]}")

  __crypto_cipher_aes_expandw _gc_key _ae_k

  # H = E(0), and its table; J0 = IV || 00000001 is the counter block for the tag, the data
  # blocks use counters 2, 3, ...
  ((_ae_x0 = _ae_x1 = _ae_x2 = _ae_x3 = 0, __CRYPTO_CIPHER_AES_ENC, __CRYPTO_AEAD_GCM_TAB,
    _gc_j0 = _gc_iv[0] << 24 | _gc_iv[1] << 16 | _gc_iv[2] << 8 | _gc_iv[3],
    _gc_j1 = _gc_iv[4] << 24 | _gc_iv[5] << 16 | _gc_iv[6] << 8 | _gc_iv[7],
    _gc_j2 = _gc_iv[8] << 24 | _gc_iv[9] << 16 | _gc_iv[10] << 8 | _gc_iv[11],
    _gc_c = 1, _gc_zh = _gc_zl = 0, 1))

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
_ae_x0=_gc_j0,_ae_x1=_gc_j1,_ae_x2=_gc_j2,_ae_x3=++_gc_c&$((0xffffffff)),__CRYPTO_CIPHER_AES_ENC,\
_ae_x0^=_gc_w0,_ae_x1^=_gc_w1,_ae_x2^=_gc_w2,_ae_x3^=_gc_w3"

  ((_gc_r = _gc_len % 16, _gc_full = _gc_len - _gc_r, 1))
  for ((_gc_i = 0; _gc_i < _gc_full; _gc_i += 16)); do
    ((_gc_crypt, _gc_hash))
    _gc_o+=("$((_ae_x0 >> 24))" "$((_ae_x0 >> 16 & 255))" "$((_ae_x0 >> 8 & 255))" "$((_ae_x0 & 255))"
            "$((_ae_x1 >> 24))" "$((_ae_x1 >> 16 & 255))" "$((_ae_x1 >> 8 & 255))" "$((_ae_x1 & 255))"
            "$((_ae_x2 >> 24))" "$((_ae_x2 >> 16 & 255))" "$((_ae_x2 >> 8 & 255))" "$((_ae_x2 & 255))"
            "$((_ae_x3 >> 24))" "$((_ae_x3 >> 16 & 255))" "$((_ae_x3 >> 8 & 255))" "$((_ae_x3 & 255))")
  done
  if ((_gc_r)); then
    # the last, short block: the output past its _gc_r bytes is zeroed before it is hashed
    # (the input is already zero there), and cut off below.  The nested conditionals are
    # parenthesized because bash 3.2 does not parse "a ? b : c ? d : e".
    ((_gc_crypt,
      _ae_x0 &= _gc_r >= 4 ? -1 : -1 << 32 - 8 * _gc_r,
      _ae_x1 &= _gc_r >= 8 ? -1 : (_gc_r <= 4 ? 0 : -1 << 64 - 8 * _gc_r),
      _ae_x2 &= _gc_r >= 12 ? -1 : (_gc_r <= 8 ? 0 : -1 << 96 - 8 * _gc_r),
      _ae_x3 &= _gc_r <= 12 ? 0 : -1 << 128 - 8 * _gc_r,
      _gc_hash))
    _gc_o+=("$((_ae_x0 >> 24))" "$((_ae_x0 >> 16 & 255))" "$((_ae_x0 >> 8 & 255))" "$((_ae_x0 & 255))"
            "$((_ae_x1 >> 24))" "$((_ae_x1 >> 16 & 255))" "$((_ae_x1 >> 8 & 255))" "$((_ae_x1 & 255))"
            "$((_ae_x2 >> 24))" "$((_ae_x2 >> 16 & 255))" "$((_ae_x2 >> 8 & 255))" "$((_ae_x2 & 255))"
            "$((_ae_x3 >> 24))" "$((_ae_x3 >> 16 & 255))" "$((_ae_x3 >> 8 & 255))" "$((_ae_x3 & 255))")
  fi
  _gc_out=("${_gc_o[@]:0:_gc_len}")

  # the length block (bit lengths of AAD and ciphertext), then tag = GHASH ^ E(J0)
  ((_gc_xh = _gc_zh ^ _gc_alen * 8, _gc_xl = _gc_zl ^ _gc_len * 8, __CRYPTO_AEAD_GCM_MUL,
    _ae_x0 = _gc_j0, _ae_x1 = _gc_j1, _ae_x2 = _gc_j2, _ae_x3 = 1, __CRYPTO_CIPHER_AES_ENC,
    _ae_x0 ^= _gc_zh >> 32 & 0xffffffff, _ae_x1 ^= _gc_zh & 0xffffffff,
    _ae_x2 ^= _gc_zl >> 32 & 0xffffffff, _ae_x3 ^= _gc_zl & 0xffffffff, 1))
  local -a _gc_t16=(
    "$((_ae_x0 >> 24))" "$((_ae_x0 >> 16 & 255))" "$((_ae_x0 >> 8 & 255))" "$((_ae_x0 & 255))"
    "$((_ae_x1 >> 24))" "$((_ae_x1 >> 16 & 255))" "$((_ae_x1 >> 8 & 255))" "$((_ae_x1 & 255))"
    "$((_ae_x2 >> 24))" "$((_ae_x2 >> 16 & 255))" "$((_ae_x2 >> 8 & 255))" "$((_ae_x2 & 255))"
    "$((_ae_x3 >> 24))" "$((_ae_x3 >> 16 & 255))" "$((_ae_x3 >> 8 & 255))" "$((_ae_x3 & 255))"
  )
  if ((_gc_open)); then
    data.bytes.eq_fast _gc_t16 _gc_tg
  else
    _gc_tag=("${_gc_t16[@]}")
  fi
}

__crypto_aead_gcm_crypt() { # KEY IV AAD IN OUT TAG
  __crypto_aead_gcm_core 0 "$@"
}

__crypto_aead_gcm_decrypt() { # KEY IV AAD CT TAG OUT [OKVAR]   OKVAR: 1 when the tag matches, else 0
  if __crypto_aead_gcm_core 1 "$1" "$2" "$3" "$4" "$6" "$5"; then set -- "${7:-}" 1; else set -- "${7:-}" 0; fi
  [[ -z $1 ]] || printf -v "$1" %s "$2"
}


# crypto.aead.gcmseal KEY IV AAD PLAINTEXT OUT TAG   AES-128-GCM encryption: ciphertext in OUT, 16-byte tag in TAG
__crypto_aead_gcmseal() {
    data.array.isarray "$5" || return 2
    data.array.isarray "$6" || return 2
  [[ $# -eq 6 ]] || return 2
  __crypto_aead_gcm_crypt "$@"
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import data.array.isarray
shlibs.import data.bytes.valid data.array.clear data.array.append
fi
if shlibs.bashbefore 4 3; then

__crypto_aead_gcm_core() {
  [ -n "$__CRYPTO_AEAD_GCM_MUL" ] || __crypto_aead_gcm_init
  local _gc_open=$1
  local _gc_k_name=$2 _gc_iv_name=$3 _gc_aad_name=$4 _gc_in_name=$5 _gc_out_name=$6 _gc_tag_name=$7
  local _gc_k_b _gc_iv_b _gc_aad_b _gc_in_b _gc_tg_b

  data.bytes.valid "$_gc_k_name" _gc_k_b || return 2
  data.bytes.valid "$_gc_iv_name" _gc_iv_b || return 2
  data.bytes.valid "$_gc_aad_name" _gc_aad_b || return 2
  data.bytes.valid "$_gc_in_name" _gc_in_b || return 2
  shlibs.isvarname "$_gc_out_name" || return 2
  shlibs.isvarname "$_gc_tag_name" || return 2

  local -a _gc_key=($_gc_k_b) _gc_iv=($_gc_iv_b)
  [ ${#_gc_key[@]} -eq 16 ] || return 2
  [ ${#_gc_iv[@]} -eq 12 ] || return 2

  local -a _gc_a=() _gc_d=() _gc_tg=()
  [ -n "$_gc_aad_b" ] && _gc_a=($_gc_aad_b)
  [ -n "$_gc_in_b" ] && _gc_d=($_gc_in_b)

  if [ "$_gc_open" -eq 1 ]; then
    data.bytes.valid "$_gc_tag_name" _gc_tg_b || return 2
    _gc_tg=($_gc_tg_b)
    [ ${#_gc_tg[@]} -eq 16 ] || return 2
  fi

  local _gc_alen=${#_gc_a[@]} _gc_len=${#_gc_d[@]} _gc_full _gc_r
  local _gc_pad=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)

  local _pad_a=$(( (16 - (_gc_alen % 16)) % 16 ))
  local _pad_d=$(( (16 - (_gc_len % 16)) % 16 ))
  [ $_pad_a -gt 0 ] && _gc_a+=("${_gc_pad[@]:0:$_pad_a}")
  [ $_pad_d -gt 0 ] && _gc_d+=("${_gc_pad[@]:0:$_pad_d}")

  local -a _ae_k=() _gc_mh=() _gc_ml=() _gc_o=()
  local _ae_x0 _ae_x1 _ae_x2 _ae_x3 _ae_y0 _ae_y1 _ae_y2 _ae_y3
  local _gc_zh _gc_zl _gc_xh _gc_xl _gc_t _gc_n _gc_i _gc_j0 _gc_j1 _gc_j2 _gc_c
  local _gc_w0 _gc_w1 _gc_w2 _gc_w3

  __crypto_cipher_aes_expandw "$_gc_k_name" _ae_k

  ((_ae_x0 = _ae_x1 = _ae_x2 = _ae_x3 = 0, __CRYPTO_CIPHER_AES_ENC, __CRYPTO_AEAD_GCM_TAB,
    _gc_j0 = _gc_iv[0] << 24 | _gc_iv[1] << 16 | _gc_iv[2] << 8 | _gc_iv[3],
    _gc_j1 = _gc_iv[4] << 24 | _gc_iv[5] << 16 | _gc_iv[6] << 8 | _gc_iv[7],
    _gc_j2 = _gc_iv[8] << 24 | _gc_iv[9] << 16 | _gc_iv[10] << 8 | _gc_iv[11],
    _gc_c = 1, _gc_zh = _gc_zl = 0, 1))

  # GHASH over additional data
  for ((_gc_i = 0; _gc_i < _gc_alen; _gc_i += 16)); do
    ((_gc_xh = _gc_zh ^ (_gc_a[_gc_i] << 56 | _gc_a[_gc_i+1] << 48 | _gc_a[_gc_i+2] << 40 | _gc_a[_gc_i+3] << 32 |
                         _gc_a[_gc_i+4] << 24 | _gc_a[_gc_i+5] << 16 | _gc_a[_gc_i+6] << 8 | _gc_a[_gc_i+7]),
      _gc_xl = _gc_zl ^ (_gc_a[_gc_i+8] << 56 | _gc_a[_gc_i+9] << 48 | _gc_a[_gc_i+10] << 40 | _gc_a[_gc_i+11] << 32 |
                         _gc_a[_gc_i+12] << 24 | _gc_a[_gc_i+13] << 16 | _gc_a[_gc_i+14] << 8 | _gc_a[_gc_i+15]),
      __CRYPTO_AEAD_GCM_MUL))
  done

  # Counter mode, and GHASH over the ciphertext
  local _gc_hash="_gc_xh=_gc_zh^(_ae_x0<<32|_ae_x1),_gc_xl=_gc_zl^(_ae_x2<<32|_ae_x3),__CRYPTO_AEAD_GCM_MUL"
  [ "$_gc_open" -eq 1 ] && _gc_hash="_gc_xh=_gc_zh^(_gc_w0<<32|_gc_w1),_gc_xl=_gc_zl^(_gc_w2<<32|_gc_w3),__CRYPTO_AEAD_GCM_MUL"

  local _gc_crypt="_gc_w0=_gc_d[_gc_i]<<24|_gc_d[_gc_i+1]<<16|_gc_d[_gc_i+2]<<8|_gc_d[_gc_i+3],\
_gc_w1=_gc_d[_gc_i+4]<<24|_gc_d[_gc_i+5]<<16|_gc_d[_gc_i+6]<<8|_gc_d[_gc_i+7],\
_gc_w2=_gc_d[_gc_i+8]<<24|_gc_d[_gc_i+9]<<16|_gc_d[_gc_i+10]<<8|_gc_d[_gc_i+11],\
_gc_w3=_gc_d[_gc_i+12]<<24|_gc_d[_gc_i+13]<<16|_gc_d[_gc_i+14]<<8|_gc_d[_gc_i+15],\
_ae_x0=_gc_j0,_ae_x1=_gc_j1,_ae_x2=_gc_j2,_ae_x3=++_gc_c&$((0xffffffff)),__CRYPTO_CIPHER_AES_ENC,\
_ae_x0^=_gc_w0,_ae_x1^=_gc_w1,_ae_x2^=_gc_w2,_ae_x3^=_gc_w3"

  ((_gc_r = _gc_len % 16, _gc_full = _gc_len - _gc_r, 1))
  for ((_gc_i = 0; _gc_i < _gc_full; _gc_i += 16)); do
    ((_gc_crypt, _gc_hash))
    _gc_o+=("$((_ae_x0 >> 24))" "$((_ae_x0 >> 16 & 255))" "$((_ae_x0 >> 8 & 255))" "$((_ae_x0 & 255))"
            "$((_ae_x1 >> 24))" "$((_ae_x1 >> 16 & 255))" "$((_ae_x1 >> 8 & 255))" "$((_ae_x1 & 255))"
            "$((_ae_x2 >> 24))" "$((_ae_x2 >> 16 & 255))" "$((_ae_x2 >> 8 & 255))" "$((_ae_x2 & 255))"
            "$((_ae_x3 >> 24))" "$((_ae_x3 >> 16 & 255))" "$((_ae_x3 >> 8 & 255))" "$((_ae_x3 & 255))")
  done
  if ((_gc_r)); then
    ((_gc_crypt,
      _ae_x0 &= _gc_r >= 4 ? -1 : -1 << 32 - 8 * _gc_r,
      _ae_x1 &= _gc_r >= 8 ? -1 : (_gc_r <= 4 ? 0 : -1 << 64 - 8 * _gc_r),
      _ae_x2 &= _gc_r >= 12 ? -1 : (_gc_r <= 8 ? 0 : -1 << 96 - 8 * _gc_r),
      _ae_x3 &= _gc_r <= 12 ? 0 : -1 << 128 - 8 * _gc_r,
      _gc_hash))
    _gc_o+=("$((_ae_x0 >> 24))" "$((_ae_x0 >> 16 & 255))" "$((_ae_x0 >> 8 & 255))" "$((_ae_x0 & 255))"
            "$((_ae_x1 >> 24))" "$((_ae_x1 >> 16 & 255))" "$((_ae_x1 >> 8 & 255))" "$((_ae_x1 & 255))"
            "$((_ae_x2 >> 24))" "$((_ae_x2 >> 16 & 255))" "$((_ae_x2 >> 8 & 255))" "$((_ae_x2 & 255))"
            "$((_ae_x3 >> 24))" "$((_ae_x3 >> 16 & 255))" "$((_ae_x3 >> 8 & 255))" "$((_ae_x3 & 255))")
  fi

  data.array.clear "$_gc_out_name"
  [ $_gc_len -gt 0 ] && data.array.append "$_gc_out_name" "${_gc_o[@]:0:$_gc_len}"

  # Length block
  ((_gc_xh = _gc_zh ^ _gc_alen * 8, _gc_xl = _gc_zl ^ _gc_len * 8, __CRYPTO_AEAD_GCM_MUL,
    _ae_x0 = _gc_j0, _ae_x1 = _gc_j1, _ae_x2 = _gc_j2, _ae_x3 = 1, __CRYPTO_CIPHER_AES_ENC,
    _ae_x0 ^= _gc_zh >> 32 & 0xffffffff, _ae_x1 ^= _gc_zh & 0xffffffff,
    _ae_x2 ^= _gc_zl >> 32 & 0xffffffff, _ae_x3 ^= _gc_zl & 0xffffffff, 1))

  local -a _gc_t16=(
    "$((_ae_x0 >> 24))" "$((_ae_x0 >> 16 & 255))" "$((_ae_x0 >> 8 & 255))" "$((_ae_x0 & 255))"
    "$((_ae_x1 >> 24))" "$((_ae_x1 >> 16 & 255))" "$((_ae_x1 >> 8 & 255))" "$((_ae_x1 & 255))"
    "$((_ae_x2 >> 24))" "$((_ae_x2 >> 16 & 255))" "$((_ae_x2 >> 8 & 255))" "$((_ae_x2 & 255))"
    "$((_ae_x3 >> 24))" "$((_ae_x3 >> 16 & 255))" "$((_ae_x3 >> 8 & 255))" "$((_ae_x3 & 255))"
  )

  if [ "$_gc_open" -eq 1 ]; then
    local _diff=0 _idx
    for ((_idx = 0; _idx < 16; _idx++)); do
      _diff=$(( _diff | (_gc_t16[_idx] ^ _gc_tg[_idx]) ))
    done
    [ $_diff -eq 0 ] || return 1
  else
    data.array.clear "$_gc_tag_name"
    data.array.append "$_gc_tag_name" "${_gc_t16[@]}"
  fi
}
fi
