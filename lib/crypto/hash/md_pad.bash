shlibs.import data.array.isarray

# See md_pad for the contract.  bash 4.3+: namerefs and native arrays.
if shlibs.bashbefore 4 3; then return 1; fi

__crypto_hash_md_pad() {
    data.array.isarray "$1" || return 2   # a data.array made by data.array.global or data.array.local
    [[ $# -eq 3 || $# -eq 4 ]] || return 2
    case ${4-0} in ''|*[!0123456789]*) return 2 ;; esac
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
