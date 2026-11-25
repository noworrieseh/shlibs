shlibs.import data.array.isarray

# See aes for the contract.  zsh: the pure code of aes.bash.  The S-box text, the round constants,
# __crypto_cipher_aes_xtime and the generator of the one-expression encryption
# (__crypto_cipher_aes_ttable_init: its template is plain arithmetic) are shared by sourcing
# aes.bash; the functions that take arrays by name are written again for zsh:
#   - no namerefs: inputs are copied with ${(@P)NAME} (before ksh_arrays is set, or ${(P)NAME} is
#     only the first element) and results assigned with set -A;
#   - ksh_arrays, because the tables and the generated expression index from 0, and c_precedences,
#     because the expression relies on C's operator precedence;
#   - the state words are "local -i", which zsh keeps as integers.
# __crypto_cipher_aes_expand (176 round-key bytes) is the word schedule unpacked to bytes, which is
# what the byte loop of aes.bash computes.  __crypto_cipher_aes_block1, the unused byte-at-a-time
# version, is bash only.
. "${SHLIBS_LIB}/crypto/cipher/aes.bash"
unfunction __crypto_cipher_aes_block1 2>/dev/null

typeset -ga __CRYPTO_SBOX __CRYPTO_XTIME __CRYPTO_T0 __CRYPTO_T1 __CRYPTO_T2 __CRYPTO_T3

__crypto_cipher_aes_init() {
  setopt localoptions ksharrays cprecedences
  [[ -n ${__CRYPTO_SBOX[0]:-} ]] && return 0
  local -i i
  for ((i = 0; i < 256; i++)); do
    __CRYPTO_SBOX[i]=$((16#${__CRYPTO_CIPHER_SBOX_HEX:$((i * 2)):2}))
    __CRYPTO_XTIME[i]=$(( (i << 1 & 255) ^ (i & 0x80 ? 0x1b : 0) ))
  done
}

# the generator of aes.bash, run with the options its template needs
functions[__crypto_cipher_aes_ttable_init_bash]=$functions[__crypto_cipher_aes_ttable_init]
__crypto_cipher_aes_ttable_init() {
  setopt localoptions ksharrays cprecedences
  [[ -n ${__CRYPTO_T0[0]:-} ]] || __crypto_cipher_aes_ttable_init_bash
}

__crypto_cipher_aes_expandw() { # KEY OUT   44 big-endian round-key words
  setopt localoptions noksharrays
  local -a _kw_key=("${(@P)1}")
  setopt ksharrays cprecedences
  __crypto_cipher_aes_init
  local -i _kw_i _kw_t
  local -a _kw_w=(
    $(( _kw_key[0] << 24 | _kw_key[1] << 16 | _kw_key[2] << 8 | _kw_key[3] ))
    $(( _kw_key[4] << 24 | _kw_key[5] << 16 | _kw_key[6] << 8 | _kw_key[7] ))
    $(( _kw_key[8] << 24 | _kw_key[9] << 16 | _kw_key[10] << 8 | _kw_key[11] ))
    $(( _kw_key[12] << 24 | _kw_key[13] << 16 | _kw_key[14] << 8 | _kw_key[15] ))
  )
  for ((_kw_i = 4; _kw_i < 44; _kw_i += 4)); do
    ((_kw_t = _kw_w[_kw_i-1],
      _kw_w[_kw_i] = _kw_w[_kw_i-4] ^ __CRYPTO_CIPHER_RCON[_kw_i>>2] << 24 ^
        (__CRYPTO_SBOX[_kw_t>>16&255] << 24 | __CRYPTO_SBOX[_kw_t>>8&255] << 16 |
         __CRYPTO_SBOX[_kw_t&255] << 8 | __CRYPTO_SBOX[_kw_t>>24]),
      _kw_w[_kw_i+1] = _kw_w[_kw_i-3] ^ _kw_w[_kw_i],
      _kw_w[_kw_i+2] = _kw_w[_kw_i-2] ^ _kw_w[_kw_i+1],
      _kw_w[_kw_i+3] = _kw_w[_kw_i-1] ^ _kw_w[_kw_i+2], 1))
  done
  set -A "$2" "${_kw_w[@]}"
}

__crypto_cipher_aes_expand() { # KEY16 OUT_RK176
  setopt localoptions ksharrays
  local -a _ke_w _ke_rk
  local -i _ke_x
  __crypto_cipher_aes_expandw "$1" _ke_w
  for _ke_x in "${_ke_w[@]}"; do
    _ke_rk+=($((_ke_x >> 24)) $((_ke_x >> 16 & 255)) $((_ke_x >> 8 & 255)) $((_ke_x & 255)))
  done
  set -A "$2" "${_ke_rk[@]}"
}

# __crypto_cipher_aes_crypt BLOCKNAME OUT   encrypt with the round-key words in the caller's _ae_k
__crypto_cipher_aes_crypt() {
  setopt localoptions noksharrays
  local -a _ac_in=("${(@P)1}")
  setopt ksharrays cprecedences
  local -i _ae_x0 _ae_x1 _ae_x2 _ae_x3 _ae_y0 _ae_y1 _ae_y2 _ae_y3
  ((_ae_x0 = _ac_in[0] << 24 | _ac_in[1] << 16 | _ac_in[2] << 8 | _ac_in[3],
    _ae_x1 = _ac_in[4] << 24 | _ac_in[5] << 16 | _ac_in[6] << 8 | _ac_in[7],
    _ae_x2 = _ac_in[8] << 24 | _ac_in[9] << 16 | _ac_in[10] << 8 | _ac_in[11],
    _ae_x3 = _ac_in[12] << 24 | _ac_in[13] << 16 | _ac_in[14] << 8 | _ac_in[15],
    __CRYPTO_CIPHER_AES_ENC))
  set -A "$2" \
    $((_ae_x0 >> 24)) $((_ae_x0 >> 16 & 255)) $((_ae_x0 >> 8 & 255)) $((_ae_x0 & 255)) \
    $((_ae_x1 >> 24)) $((_ae_x1 >> 16 & 255)) $((_ae_x1 >> 8 & 255)) $((_ae_x1 & 255)) \
    $((_ae_x2 >> 24)) $((_ae_x2 >> 16 & 255)) $((_ae_x2 >> 8 & 255)) $((_ae_x2 & 255)) \
    $((_ae_x3 >> 24)) $((_ae_x3 >> 16 & 255)) $((_ae_x3 >> 8 & 255)) $((_ae_x3 & 255))
}

__crypto_cipher_aes_block() { # IN16 RK176 OUT16
  setopt localoptions noksharrays
  local -a _ab_rk=("${(@P)2}")
  setopt ksharrays cprecedences
  __crypto_cipher_aes_ttable_init
  local -a _ae_k
  local -i _ab_i _ab_j
  for ((_ab_i = 0, _ab_j = 0; _ab_i < 44; _ab_i++, _ab_j += 4)); do
    _ae_k[_ab_i]=$(( _ab_rk[_ab_j] << 24 | _ab_rk[_ab_j+1] << 16 | _ab_rk[_ab_j+2] << 8 | _ab_rk[_ab_j+3] ))
  done
  __crypto_cipher_aes_crypt "$1" "$3"
}

__crypto_cipher_aes() { # KEY BLOCK OUT
  data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
  [[ $# -eq 3 ]] || return 2
  setopt localoptions ksharrays cprecedences
  __crypto_cipher_aes_ttable_init
  local -a _ae_k
  __crypto_cipher_aes_expandw "$1" _ae_k || return
  __crypto_cipher_aes_crypt "$2" "$3"
}
