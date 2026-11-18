
# See hkdf for the contract.  bash 4.3+: pure-bash code from bashcurl's bash_crypto.sh (no external
# tools); byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/hash/hkdf"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import crypto.hash.hmac data.bytes.fromstr

__crypto_hash_hkdf_extract() { # SALT IKM OUT
  local -n _he_salt=$1 _he_ikm=$2 _he_out=$3
  crypto.hash.hmac _he_salt _he_ikm _he_out
}

__crypto_hash_hkdf_expand() { # PRK INFO OUT LEN
  local -n _ex_prk=$1 _ex_info=$2 _ex_out=$3
  local len=$4
  local -a t=() result=()
  local counter=1
  local -a block th
  while (( ${#result[@]} < len )); do
    block=("${t[@]}" "${_ex_info[@]}" "$counter")
    crypto.hash.hmac _ex_prk block th
    t=("${th[@]}")
    result+=("${th[@]}")
    counter=$((counter + 1))
  done
  _ex_out=("${result[@]:0:len}")
}

__crypto_hash_hkdf_label() { # SECRET LABEL CONTEXT OUT LEN
  local -n _el_secret=$1 _el_ctx=$3 _el_out=$4
  local label=$2 len=$5
  local full="tls13 $label"
  local -a info=()
  info+=("$(( (len >> 8) & 255 ))" "$(( len & 255 ))")
  info+=("${#full}")
  local i cp
  for ((i = 0; i < ${#full}; i++)); do
    printf -v cp '%d' "'${full:i:1}"
    info+=("$cp")
  done
  info+=("${#_el_ctx[@]}")
  info+=("${_el_ctx[@]}")
  __crypto_hash_hkdf_expand _el_secret info _el_out "$len"
}


# crypto.hash.hkdf SALT IKM INFO LENGTH OUT   HKDF-SHA256 (RFC 5869): extract, then expand to LENGTH bytes
__crypto_hash_hkdf() {
  [[ $# -eq 5 ]] || return 2
  local -a __crypto_hash_hkdf_prk
  __crypto_hash_hkdf_extract "$1" "$2" __crypto_hash_hkdf_prk
  __crypto_hash_hkdf_expand __crypto_hash_hkdf_prk "$3" "$5" "$4"
}
