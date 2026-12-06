# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.local
shlibs.import data.array.isarray

# See bytes for the contract.  bash 4.3+: pure bash (no external tools), from bashcurl's
# bash_crypto.sh; byte arrays are passed by name (namerefs).
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

shlibs.import crypto.hash.sha256.bytes

# ---------------------------------------------------------------------------
# HMAC-SHA256 / HKDF
# ---------------------------------------------------------------------------

__CRYPTO_HASH_HMAC_ZERO=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
                    0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)

__crypto_hash_hmac_bytes() { # KEY MSG OUT
  data.array.isarray "$3" || return 2
  [[ $# -eq 3 ]] || return 2
  local -n _h_key=$1 _h_msg=$2 _h_out=$3
  local -a _h_k _h_ih=() _h_im=() _h_om=()
  local -i _h_i
  if (( ${#_h_key[@]} > 64 )); then
    crypto.hash.sha256.bytes _h_key _h_k
  else
    _h_k=("${_h_key[@]}")
  fi
  # the key, zero-padded to the 64-byte block
  _h_k+=("${__CRYPTO_HASH_HMAC_ZERO[@]:${#_h_k[@]}}")

  # inner and outer pads (key ^ 0x36, key ^ 0x5c); the work is in the loop header
  for ((_h_i = 0; _h_i < 64; _h_im[_h_i] = _h_k[_h_i] ^ 0x36, _h_om[_h_i] = _h_k[_h_i] ^ 0x5c, _h_i++)); do :; done
  _h_im+=("${_h_msg[@]}")
  crypto.hash.sha256.bytes _h_im _h_ih
  _h_om+=("${_h_ih[@]}")
  crypto.hash.sha256.bytes _h_om _h_out
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import data.array.isarray
shlibs.import crypto.hash.sha256.bytes crypto.hash._common
fi
if shlibs.bashbefore 4 3; then

__crypto_hash_hmac_bytes() {
    data.array.isarray "$3" || return 2
  [ $# -eq 3 ] || return 2
  shlibs.isvarname "$3" || return 2
  local _h_i
  local -a _h_k _h_kh _h_m _h_ih _h_ih2 _h_im _h_om
  _h_k=()
  _h_kh=()
  _h_m=()
  _h_ih=()
  _h_ih2=()
  _h_im=()
  _h_om=()
  __crypto_hash_copy_in "$1" _h_k || return 2
  __crypto_hash_copy_in "$2" _h_m || return 2
  if [ ${#_h_k[@]} -gt 64 ]; then
    crypto.hash.sha256.bytes "$1" _h_kh || return
    __crypto_hash_copy_in _h_kh _h_k || return
  fi
  _h_k+=("${__CRYPTO_HASH_HMAC_ZERO[@]:${#_h_k[@]}}")
  for ((_h_i = 0; _h_i < 64; _h_im[_h_i] = _h_k[_h_i] ^ 0x36, _h_om[_h_i] = _h_k[_h_i] ^ 0x5c, _h_i++)); do :; done
  _h_im+=("${_h_m[@]}")
  crypto.hash.sha256.bytes _h_im _h_ih || return
  __crypto_hash_copy_in _h_ih _h_ih2 || return
  _h_om+=("${_h_ih2[@]}")
  crypto.hash.sha256.bytes _h_om "$3"
}
fi
