# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See hkdf for the contract.  zsh: hkdf.bash without namerefs.  __crypto_hash_hkdf (which only passes
# names on) comes from hkdf.bash; the steps that read or build arrays are written again, reading with
# ${(@P)NAME} and assigning with set -A.
shlibs.base bash
shlibs.import data.array.local data.array.clear

__crypto_hash_hkdf_extract() { # SALT IKM OUT
  crypto.hash.hmac.bytes "$1" "$2" "$3"
}

__crypto_hash_hkdf_expand() { # PRK INFO OUT LEN
  setopt localoptions noksharrays
  data.array.local _ex_info _ex_t _ex_r _ex_blk
  local -i _ex_len=$4 _ex_c=1
  local _ex_n
  data.array.fill _ex_info "${(@P)2}"
  data.array.clear _ex_t _ex_r
  while :; do
    data.array.length _ex_r _ex_n || return 2
    (( _ex_n < _ex_len )) || break
    data.array.fill _ex_blk "${_ex_t[@]}" "${_ex_info[@]}" "$_ex_c"
    crypto.hash.hmac.bytes "$1" _ex_blk _ex_t || return 1
    data.array.append _ex_r "${_ex_t[@]}" || return 2   # a failure here would loop forever
    (( _ex_c++, 1 ))
  done
  data.array.slice _ex_r 0 "$_ex_len" "$3"
}

# TLS 1.3 HKDF-Expand-Label: the label's bytes come from one printf over its characters.
__crypto_hash_hkdf_label() { # SECRET LABEL CONTEXT OUT LEN
  setopt localoptions noksharrays
  local _el_full="tls13 $2"
  local -i _el_len=$5
  data.array.local _el_info _el_lb
  local _el_n
  data.bytes.fromstr "$_el_full" _el_lb || return 1
  data.array.length "$3" _el_n || return 2
  data.array.fill _el_info "$(( _el_len >> 8 & 255 ))" "$(( _el_len & 255 ))" "${#_el_full}" "${_el_lb[@]}" "$_el_n" "${(@P)3}"
  __crypto_hash_hkdf_expand "$1" _el_info "$4" "$_el_len"
}
