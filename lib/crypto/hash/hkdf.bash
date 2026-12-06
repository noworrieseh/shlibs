# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See hkdf for the contract.  bash 4.3+: pure-bash code from bashcurl's bash_crypto.sh (no external
# tools); byte arrays are passed by name (namerefs).
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

shlibs.import crypto.hash.hmac.bytes data.bytes.fromstr data.array.length data.array.clear data.array.fill data.array.append data.array.slice data.array.local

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
    data.array.append result "${th[@]}" || return 2   # a failure here would loop forever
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
    data.array.append info "$cp"
  done
  data.array.length _el_ctx _el_n || return 2
  data.array.append info "$_el_n" "${_el_ctx[@]}"
  __crypto_hash_hkdf_expand _el_secret info _el_out "$len"
}


# crypto.hash.hkdf SALT IKM INFO LENGTH OUT   HKDF-SHA256 (RFC 5869): extract, then expand to LENGTH bytes
__crypto_hash_hkdf() {
    data.array.isarray "$5" || return 2
  [[ $# -eq 5 ]] || return 2
  data.array.local __crypto_hash_hkdf_prk
  __crypto_hash_hkdf_extract "$1" "$2" __crypto_hash_hkdf_prk
  __crypto_hash_hkdf_expand __crypto_hash_hkdf_prk "$3" "$5" "$4"
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import data.array.local
shlibs.import data.array.isarray
shlibs.import crypto.hash.hmac.bytes data.bytes.fromstr data.bytes.valid data.array.clear data.array.append
fi
if shlibs.bashbefore 4 3; then

__crypto_hash_hkdf_extract() { # SALT IKM OUT
    crypto.hash.hmac.bytes "$1" "$2" "$3"
}

__crypto_hash_hkdf_expand() { # PRK INFO OUT LEN
    data.array.local __hkdf_block __hkdf_th
    local _prk=$1 _info=$2 _out=$3 _len=$4
    local _info_bytes _prk_bytes
    data.bytes.valid "$_info" _info_bytes || return 2
    data.bytes.valid "$_prk" _prk_bytes || return 2
    shlibs.isvarname "$_out" || return 2

    local _t_bytes="" _result_bytes="" _counter=1
    local _th_bytes _res_count=0

    while [ $_res_count -lt $_len ]; do
        data.array.clear __hkdf_block
        if [ -n "$_t_bytes" ]; then
            data.array.append __hkdf_block $_t_bytes
        fi
        if [ -n "$_info_bytes" ]; then
            data.array.append __hkdf_block $_info_bytes
        fi
        data.array.append __hkdf_block $_counter

        crypto.hash.hmac.bytes "$_prk" __hkdf_block __hkdf_th || return $?
        data.bytes.valid __hkdf_th _th_bytes || return 2

        _t_bytes=$_th_bytes
        if [ -n "$_result_bytes" ]; then
            _result_bytes="$_result_bytes $_th_bytes"
        else
            _result_bytes="$_th_bytes"
        fi
        set -- $_result_bytes
        _res_count=$#
        _counter=$((_counter + 1))
    done

    set -- $_result_bytes
    local _final_bytes="" _i=0 _b
    for _b in "$@"; do
        [ $_i -ge $_len ] && break
        _final_bytes="${_final_bytes}${_b} "
        _i=$((_i + 1))
    done
    _final_bytes=${_final_bytes% }

    data.array.clear "$_out"
    data.array.append "$_out" $_final_bytes
}

__crypto_hash_hkdf_label() { # SECRET LABEL CONTEXT OUT LEN
    data.array.local __hkdf_lfull __hkdf_info
    local _secret=$1 _label=$2 _ctx=$3 _out=$4 _len=$5
    local _full="tls13 $_label"
    local _ctx_bytes=""
    data.bytes.valid "$_ctx" _ctx_bytes || return 2
    set -- $_ctx_bytes
    local _ctx_len=$#

    data.bytes.fromstr "$_full" __hkdf_lfull || return 2
    local _full_bytes=""
    data.bytes.valid __hkdf_lfull _full_bytes || return 2
    set -- $_full_bytes
    local _full_len=$#

    data.array.clear __hkdf_info
    data.array.append __hkdf_info $(( (_len >> 8) & 255 )) $(( _len & 255 ))
    data.array.append __hkdf_info $_full_len
    data.array.append __hkdf_info $_full_bytes
    data.array.append __hkdf_info $_ctx_len
    if [ $_ctx_len -gt 0 ]; then
        data.array.append __hkdf_info $_ctx_bytes
    fi
    __crypto_hash_hkdf_expand "$_secret" __hkdf_info "$_out" "$_len"
}
fi
