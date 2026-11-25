shlibs.import data.array.local
shlibs.import data.array.isarray

# POSIX sh (dash) variant of hash/hmac.  See hmac for the contract.  Byte arrays are data.array.*
# proxies here (no native arrays, [[ ]], (( )) or ${x:i:n}); crypto.hash.sha256 reads and writes the
# same proxies, so the three hashes run entirely in the shell.

shlibs.import crypto.hash.sha256 data.array.length data.array.get data.array.set data.array.fill data.array.push data.array.repeat data.array.concat

__crypto_hash_hmac() { # KEY MSG OUT
  data.array.local __crypto_hash_hmac_k __crypto_hash_hmac_kh __crypto_hash_hmac_im __crypto_hash_hmac_om __crypto_hash_hmac_ih
  data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" "$2" "$3" || return 2
    local __hm_key=$1 __hm_n=0 __hm_i=0 __hm_v

    # The key, hashed when longer than a block, then zero-padded to one 64-byte block.
    data.array.length "$__hm_key" __hm_n || return 2
    data.array.repeat __crypto_hash_hmac_k 64 0 || return 2
    if [ "$__hm_n" -gt 64 ]; then
        crypto.hash.sha256 "$__hm_key" __crypto_hash_hmac_kh || return $?
        __hm_key=__crypto_hash_hmac_kh
        data.array.length "$__hm_key" __hm_n || return 2
    fi
    while [ "$__hm_i" -lt "$__hm_n" ]; do
        data.array.get "$__hm_key" "$__hm_i" __hm_v || return 2
        data.array.set __crypto_hash_hmac_k "$__hm_i" "$__hm_v" || return 2
        __hm_i=$((__hm_i + 1))
    done

    # Inner and outer pads: key ^ 0x36, key ^ 0x5c.
    data.array.fill __crypto_hash_hmac_im || return 2
    data.array.fill __crypto_hash_hmac_om || return 2
    __hm_i=0
    while [ "$__hm_i" -lt 64 ]; do
        data.array.get __crypto_hash_hmac_k "$__hm_i" __hm_v || return 2
        data.array.push __crypto_hash_hmac_im "$((__hm_v ^ 0x36))" || return 2
        data.array.push __crypto_hash_hmac_om "$((__hm_v ^ 0x5c))" || return 2
        __hm_i=$((__hm_i + 1))
    done

    data.array.concat __crypto_hash_hmac_im "$2" || return 2
    crypto.hash.sha256 __crypto_hash_hmac_im __crypto_hash_hmac_ih || return $?
    data.array.concat __crypto_hash_hmac_om __crypto_hash_hmac_ih || return 2
    crypto.hash.sha256 __crypto_hash_hmac_om "$3"
}

__crypto_hash_hmac256() { # KEY MSG OUT (alias)
    __crypto_hash_hmac "$@"
}
