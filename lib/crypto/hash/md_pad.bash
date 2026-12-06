# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray str.isdigit

# See md_pad for the contract.  bash 4.3+: namerefs and native arrays.

__crypto_hash_md_pad() {
    data.array.isarray "$1" || return 2
    [[ $# -eq 3 || $# -eq 4 ]] || return 2
    str.isdigit "${4-0}" || return 2
    shlibs.isvarname "$1" || return 2
    case $2 in 64|128) ;; *) return 2 ;; esac
    case $3 in 8|16) ;; *) return 2 ;; esac
    local -n __chp_m=$1
    local __chp_block=$2 __chp_lenbytes=$3 __chp_bits=${#__chp_m[@]}
    local __chp_i __chp_v __chp_target=$(($2 - $3))
    (( __chp_bits = __chp_bits * 8, 1 ))
    [[ $# -lt 4 ]] || (( __chp_bits = 10#$4 * 8, 1 ))
    __chp_m+=(128)
    while (( ${#__chp_m[@]} % __chp_block != __chp_target )); do
        __chp_m+=(0)
    done
    if (( __chp_lenbytes == 16 )); then
        __chp_m+=(0 0 0 0 0 0 0 0)
    fi
    for ((__chp_i = 56; __chp_i >= 0; __chp_i -= 8)); do
        __chp_m+=( "$(( __chp_bits >> __chp_i & 255 ))" )
    done
    return 0
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import data.array.isarray str.isdigit
fi
if shlibs.bashbefore 4 3; then

# crypto.hash.md_pad ARRAYVAR BLOCK LENBYTES [TOTALBYTES]   append Merkle-Damgard padding to a native byte array.
#
# ARRAYVAR is a native byte array: 0x80, zeros until LENBYTES bytes are left in a BLOCK-sized block,
# then the original bit length as LENBYTES big-endian bytes (BLOCK 64 or 128, LENBYTES 8 or 16).
# The top LENBYTES-8 bytes of the length are zero, as in SHA-384.  TOTALBYTES, when given, is the
# length of the whole message, for an incremental hash whose ARRAYVAR holds only the last partial block
# (crypto.hash.sha256.final): the zeros still fill ARRAYVAR's own last block, and only the length field
# says TOTALBYTES (its length is TOTALBYTES mod BLOCK, so the two agree).  Status 0; 2 for bad arguments.
#
# The SHA implementations already hold their message in a native array, so every variant edits that
# array in place; there is no proxy/native bridge here.
__crypto_hash_md_pad() {
    data.array.isarray "$1" || return 2
    [ $# -eq 3 ] || [ $# -eq 4 ] || return 2
    str.isdigit "${4-0}" || return 2
    shlibs.isvarname "$1" || return 2
    case $2 in 64|128) ;; *) return 2 ;; esac
    case $3 in 8|16) ;; *) return 2 ;; esac
    local __chp_block=$2 __chp_lenbytes=$3 __chp_target=$(($2 - $3))
    local __chp_n __chp_bits __chp_i __chp_v
    eval "__chp_n=\${#$1[@]}"
    __chp_bits=$((__chp_n * 8))
    [ $# -lt 4 ] || __chp_bits=$(( 10#$4 * 8 ))
    eval "$1+=(128)"
    while :; do
        eval "__chp_n=\${#$1[@]}"
        [ $((__chp_n % __chp_block)) -eq $__chp_target ] && break
        eval "$1+=(0)"
    done
    if [ $__chp_lenbytes -eq 16 ]; then
        eval "$1+=(0 0 0 0 0 0 0 0)"
    fi
    for ((__chp_i = 56; __chp_i >= 0; __chp_i -= 8)); do
        __chp_v=$((__chp_bits >> __chp_i & 255))
        eval "$1+=(\$__chp_v)"
    done
    return 0
}
fi
