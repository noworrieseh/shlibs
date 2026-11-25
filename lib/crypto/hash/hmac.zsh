shlibs.import data.array.isarray

# See hmac for the contract.  zsh: hmac.bash without namerefs.  Its zero block is shared by sourcing
# it; the functions are written again, reading the arrays with ${(@P)NAME} and assigning with set -A.
. "${SHLIBS_LIB}/crypto/hash/hmac.bash"

__crypto_hash_hmac() { # KEY MSG OUT
  data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
  [[ $# -eq 3 ]] || return 2
  setopt localoptions noksharrays
  local -a _h_k _h_ih _h_im _h_om
  local -i _h_i
  if (( ${(P)#1} > 64 )); then
    crypto.hash.sha256 "$1" _h_k
  else
    _h_k=("${(@P)1}")
  fi
  # the key, zero-padded to the 64-byte block, then the inner and outer pads (key ^ 0x36, key ^ 0x5c)
  _h_k+=("${(@)__CRYPTO_HASH_HMAC_ZERO[${#_h_k}+1,64]}")
  for ((_h_i = 1; _h_i <= 64; _h_im[_h_i] = _h_k[_h_i] ^ 0x36, _h_om[_h_i] = _h_k[_h_i] ^ 0x5c, _h_i++)); do :; done
  _h_im+=("${(@P)2}")
  crypto.hash.sha256 _h_im _h_ih
  _h_om+=("${_h_ih[@]}")
  crypto.hash.sha256 _h_om "$3"
}

__crypto_hash_hmac256() { # KEY MSG OUT (alias)
  __crypto_hash_hmac "$@"
}
