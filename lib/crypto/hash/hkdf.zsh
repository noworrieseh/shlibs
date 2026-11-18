
# See hkdf for the contract.  zsh: hkdf.bash without namerefs.  __crypto_hash_hkdf (which only passes
# names on) comes from hkdf.bash; the steps that read or build arrays are written again, reading with
# ${(@P)NAME} and assigning with set -A.
. "${SHLIBS_LIB}/crypto/hash/hkdf.bash"

__crypto_hash_hkdf_extract() { # SALT IKM OUT
  crypto.hash.hmac "$1" "$2" "$3"
}

__crypto_hash_hkdf_expand() { # PRK INFO OUT LEN
  setopt localoptions noksharrays
  local -a _ex_info=("${(@P)2}") _ex_t _ex_r _ex_blk
  local -i _ex_len=$4 _ex_c=1
  while (( ${#_ex_r} < _ex_len )); do
    _ex_blk=("${_ex_t[@]}" "${_ex_info[@]}" $_ex_c)
    crypto.hash.hmac "$1" _ex_blk _ex_t
    _ex_r+=("${_ex_t[@]}")
    (( _ex_c++, 1 ))
  done
  set -A "$3" "${(@)_ex_r[1,_ex_len]}"
}

# TLS 1.3 HKDF-Expand-Label: the label's bytes come from one printf over its characters.
__crypto_hash_hkdf_label() { # SECRET LABEL CONTEXT OUT LEN
  setopt localoptions noksharrays
  local _el_full="tls13 $2"
  local -i _el_len=$5
  local -a _el_info _el_lb
  data.bytes.fromstr "$_el_full" _el_lb
  _el_info=($(( _el_len >> 8 & 255 )) $(( _el_len & 255 )) ${#_el_full} "${_el_lb[@]}" ${(P)#3} "${(@P)3}")
  __crypto_hash_hkdf_expand "$1" _el_info "$4" "$_el_len"
}
