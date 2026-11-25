shlibs.import data.array.local
shlibs.import data.array.isarray

# See hmac for the contract.  bash 4.3+: pure bash (no external tools), from bashcurl's
# bash_crypto.sh; byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/hash/hmac"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import crypto.hash.sha256

# ---------------------------------------------------------------------------
# HMAC-SHA256 / HKDF
# ---------------------------------------------------------------------------

__CRYPTO_HASH_HMAC_ZERO=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
                    0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)

__crypto_hash_hmac() { # KEY MSG OUT
  data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
  [[ $# -eq 3 ]] || return 2
  local -n _h_key=$1 _h_msg=$2 _h_out=$3
  local -a _h_k _h_ih=() _h_im=() _h_om=()
  local -i _h_i
  if (( ${#_h_key[@]} > 64 )); then
    crypto.hash.sha256 _h_key _h_k
  else
    _h_k=("${_h_key[@]}")
  fi
  # the key, zero-padded to the 64-byte block
  _h_k+=("${__CRYPTO_HASH_HMAC_ZERO[@]:${#_h_k[@]}}")

  # inner and outer pads (key ^ 0x36, key ^ 0x5c); the work is in the loop header
  for ((_h_i = 0; _h_i < 64; _h_im[_h_i] = _h_k[_h_i] ^ 0x36, _h_om[_h_i] = _h_k[_h_i] ^ 0x5c, _h_i++)); do :; done
  _h_im+=("${_h_msg[@]}")
  crypto.hash.sha256 _h_im _h_ih
  _h_om+=("${_h_ih[@]}")
  crypto.hash.sha256 _h_om _h_out
}

__crypto_hash_hmac256() { # KEY MSG OUT (alias)
  local -n _hm_k=$1 _hm_m=$2 _hm_o=$3
  __crypto_hash_hmac _hm_k _hm_m _hm_o
}
