shlibs.import data.array.isarray

# crypto.hash.md_pad ARRAYVAR BLOCK LENBYTES [TOTALBYTES]   append Merkle-Damgard padding to a data.array.* byte array.
#
# ARRAYVAR is a proxy byte array: 0x80, zeros until LENBYTES bytes are left in a BLOCK-sized block,
# then the original bit length as LENBYTES big-endian bytes (BLOCK 64 or 128, LENBYTES 8 or 16).
# The top LENBYTES-8 bytes of the length are zero, as in SHA-384.  TOTALBYTES, when given, is the
# length of the whole message, for an incremental hash whose ARRAYVAR holds only the last partial block
# (crypto.hash.sha256.final): the zeros still fill ARRAYVAR's own last block, and only the length field
# says TOTALBYTES (its length is TOTALBYTES mod BLOCK, so the two agree).  Status 0; 2 for bad arguments.
#
# sh: no native arrays, so the array is edited in place through data.array.length / push.  Push takes
# all the zero bytes in one call, instead of one call per byte.
shlibs.import data.array.length data.array.push

__crypto_hash_md_pad() {
    data.array.isarray "$1" || return 2   # a data.array made by data.array.global or data.array.local
    [ $# -eq 3 ] || [ $# -eq 4 ] || return 2
    case ${4-0} in ''|*[!0123456789]*) return 2 ;; esac
    shlibs.isvarname "$1" || return 2
    case $2 in 64|128) ;; *) return 2 ;; esac
    case $3 in 8|16) ;; *) return 2 ;; esac
    local __chp_block=$2 __chp_lenbytes=$3 __chp_target=$(($2 - $3))
    local __chp_n __chp_bits __chp_i __chp_v __chp_zeros

    data.array.length "$1" __chp_n || return 2
    __chp_bits=$((__chp_n * 8))
    if [ $# -eq 4 ]; then
        __chp_v=${4#"${4%%[!0]*}"}
        __chp_bits=$(( ${__chp_v:-0} * 8 ))
    fi
    data.array.push "$1" 128 || return 2

    data.array.length "$1" __chp_n || return 2
    __chp_zeros=
    while [ $((__chp_n % __chp_block)) -ne $__chp_target ]; do
        __chp_zeros="${__chp_zeros} 0"
        __chp_n=$((__chp_n + 1))
    done
    [ -z "$__chp_zeros" ] || data.array.push "$1" ${__chp_zeros# } || return 2

    if [ $__chp_lenbytes -eq 16 ]; then
        data.array.push "$1" 0 0 0 0 0 0 0 0 || return 2
    fi
    __chp_i=56
    while [ $__chp_i -ge 0 ]; do
        __chp_v=$((__chp_bits >> __chp_i & 255))
        data.array.push "$1" "$__chp_v" || return 2
        __chp_i=$((__chp_i - 8))
    done
    return 0
}
