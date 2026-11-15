
# See hmac for the contract.  bash 4.3+: pure-bash code from bashcurl's bash_crypto.sh (no external
# tools); byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/hmac"; return; fi

shlibs.import crypto.util crypto.sha256

# ---------------------------------------------------------------------------
# HMAC-SHA256 / HKDF
# ---------------------------------------------------------------------------

__crypto_hmac() { # KEY MSG OUT
  [[ $# -eq 3 ]] || return 2
  local -n _h_key=$1 _h_msg=$2 _h_out=$3
  local -a k=()
  local i
  if (( ${#_h_key[@]} > 64 )); then
    local -a _h_kh
    crypto.sha256 _h_key _h_kh
    k=("${_h_kh[@]}")
  else
    k=("${_h_key[@]}")
  fi
  while (( ${#k[@]} < 64 )); do k+=(0); done

  local -a ipad=() opad=() innerhash=()
  for ((i = 0; i < 64; i++)); do
    ipad+=("$(( k[i] ^ 0x36 ))")
    opad+=("$(( k[i] ^ 0x5c ))")
  done
  local -a imsg=("${ipad[@]}" "${_h_msg[@]}")
  crypto.sha256 imsg innerhash
  local -a omsg=("${opad[@]}" "${innerhash[@]}")
  crypto.sha256 omsg _h_out
}

__crypto_hmac256() { # KEY MSG OUT (alias)
  local -n _hm_k=$1 _hm_m=$2 _hm_o=$3
  __crypto_hmac _hm_k _hm_m _hm_o
}
