shlibs.import data.array.isarray

# See hkdf for the contract.  bash 4.3+: pure-bash code from bashcurl's bash_crypto.sh (no external
# tools); byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/hash/hkdf"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import crypto.hash.hmac.bytes data.bytes.fromstr data.array.length data.array.clear data.array.fill data.array.push data.array.slice data.array.local

__crypto_hash_hkdf_extract() { # SALT IKM OUT
  local -n _he_salt=$1 _he_ikm=$2 _he_out=$3
  crypto.hash.hmac.bytes _he_salt _he_ikm _he_out
}

__crypto_hash_hkdf_expand() { # PRK INFO OUT LEN
  local -n _ex_prk=$1 _ex_info=$2 _ex_out=$3
  local len=$4
  data.array.local t result block th
  local _ex_n counter=1
  data.array.clear t result
  while :; do
    data.array.length result _ex_n || return 2
    (( _ex_n < len )) || break
    data.array.fill block "${t[@]}" "${_ex_info[@]}" "$counter" || return 2
    crypto.hash.hmac.bytes _ex_prk block th || return 1
    data.array.fill t "${th[@]}" || return 2
    data.array.push result "${th[@]}" || return 2   # a failure here would loop forever
    counter=$((counter + 1))
  done
  data.array.slice result 0 "$len" _ex_out
}

__crypto_hash_hkdf_label() { # SECRET LABEL CONTEXT OUT LEN
  local -n _el_secret=$1 _el_ctx=$3 _el_out=$4
  local label=$2 len=$5
  local full="tls13 $label"
  data.array.local info
  local _el_n i cp
  data.array.fill info "$(( (len >> 8) & 255 ))" "$(( len & 255 ))" "${#full}"
  for ((i = 0; i < ${#full}; i++)); do
    printf -v cp '%d' "'${full:i:1}"
    data.array.push info "$cp"
  done
  data.array.length _el_ctx _el_n || return 2
  data.array.push info "$_el_n" "${_el_ctx[@]}"
  __crypto_hash_hkdf_expand _el_secret info _el_out "$len"
}


# crypto.hash.hkdf SALT IKM INFO LENGTH OUT   HKDF-SHA256 (RFC 5869): extract, then expand to LENGTH bytes
__crypto_hash_hkdf() {
    data.array.isarray "$5" || return 2   # a data.array made by data.array.global or data.array.local
  [[ $# -eq 5 ]] || return 2
  data.array.local __crypto_hash_hkdf_prk
  __crypto_hash_hkdf_extract "$1" "$2" __crypto_hash_hkdf_prk
  __crypto_hash_hkdf_expand __crypto_hash_hkdf_prk "$3" "$5" "$4"
}
