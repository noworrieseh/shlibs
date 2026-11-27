shlibs.import data.array.local
shlibs.import data.array.isarray

# POSIX sh (dash) variant of hash/hkdf.  See hkdf for the contract.  The portable default is already
# written with data.array.*; this file keeps the same steps and internal functions, with the arrays
# held as data.array.* proxies (the sh form of a byte array) and no shell-only syntax.

shlibs.import crypto.hash.hmac.bytes data.bytes.fromstr data.bytes.valid data.array.clear data.array.push

# crypto.hash.hkdf SALT IKM INFO LENGTH OUT   HKDF-SHA256 (RFC 5869)

__crypto_hash_hkdf_extract() { # SALT IKM OUT
    [ $# -eq 3 ] || return 2
    crypto.hash.hmac.bytes "$1" "$2" "$3"
}

__crypto_hash_hkdf_expand() { # PRK INFO OUT LEN
    data.array.local __hkdf_block __hkdf_th
    [ $# -eq 4 ] || return 2
    local _prk=$1 _info=$2 _out=$3 _len=$4
    local _info_bytes _prk_bytes
    data.bytes.valid "$_info" _info_bytes || return 2
    data.bytes.valid "$_prk" _prk_bytes || return 2
    shlibs.isvarname "$_out" || return 2

    local _t_bytes="" _result_bytes="" _counter=1
    local _th_bytes _res_count=0

    # data.bytes.valid gives space-separated decimal bytes; leaving those expansions unquoted here
    # (and in the label below) is what turns them into one array element per byte.
    while [ "$_res_count" -lt "$_len" ]; do
        data.array.clear __hkdf_block || return 2
        if [ -n "$_t_bytes" ]; then
            data.array.push __hkdf_block $_t_bytes || return 2
        fi
        if [ -n "$_info_bytes" ]; then
            data.array.push __hkdf_block $_info_bytes || return 2
        fi
        data.array.push __hkdf_block "$_counter" || return 2

        crypto.hash.hmac.bytes "$_prk" __hkdf_block __hkdf_th || return $?
        data.bytes.valid __hkdf_th _th_bytes || return 2

        _t_bytes=$_th_bytes
        if [ -n "$_result_bytes" ]; then
            _result_bytes="$_result_bytes $_th_bytes"
        else
            _result_bytes=$_th_bytes
        fi
        set -- $_result_bytes
        _res_count=$#
        _counter=$((_counter + 1))
    done

    set -- $_result_bytes
    local _final_bytes="" _i=0 _b
    for _b in "$@"; do
        [ "$_i" -ge "$_len" ] && break
        _final_bytes="${_final_bytes}${_b} "
        _i=$((_i + 1))
    done
    _final_bytes=${_final_bytes% }

    data.array.clear "$_out" || return 2
    data.array.push "$_out" $_final_bytes || return 2
}

__crypto_hash_hkdf_label() { # SECRET LABEL CONTEXT OUT LEN
    data.array.local __hkdf_lfull __hkdf_info
    [ $# -eq 5 ] || return 2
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

    data.array.clear __hkdf_info || return 2
    data.array.push __hkdf_info "$(((_len >> 8) & 255))" "$((_len & 255))" || return 2
    data.array.push __hkdf_info "$_full_len" || return 2
    data.array.push __hkdf_info $_full_bytes || return 2
    data.array.push __hkdf_info "$_ctx_len" || return 2
    if [ "$_ctx_len" -gt 0 ]; then
        data.array.push __hkdf_info $_ctx_bytes || return 2
    fi
    __crypto_hash_hkdf_expand "$_secret" __hkdf_info "$_out" "$_len"
}

__crypto_hash_hkdf() {
    data.array.isarray "$5" || return 2   # a data.array made by data.array.global or data.array.local
    [ $# -eq 5 ] || return 2
    data.array.local __hkdf_prk
    __crypto_hash_hkdf_extract "$1" "$2" __hkdf_prk || return $?
    __crypto_hash_hkdf_expand __hkdf_prk "$3" "$5" "$4"
}
