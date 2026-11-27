shlibs.import data.array.isarray

# See md_pad for the contract.  zsh: the zero bytes are one ${(l:N::0:)} expansion, split into
# digits, as in sha256.zsh and sha384.zsh before they shared this function.
__crypto_hash_md_pad() {
    data.array.isarray "$1" || return 2   # a data.array made by data.array.global or data.array.local
    [[ $# -eq 3 || $# -eq 4 ]] || return 2
    case ${4-0} in ''|*[!0123456789]*) return 2 ;; esac
    shlibs.isvarname "$1" || return 2
    case $2 in 64|128) ;; *) return 2 ;; esac
    case $3 in 8|16) ;; *) return 2 ;; esac
    setopt localoptions noksharrays
    local -a __chp_a=("${(@P)1}")
    local -i __chp_n=${#__chp_a} __chp_block=$2 __chp_lenbytes=$3
    local -i __chp_bits __chp_z __chp_i __chp_target=$(($2 - $3))
    (( __chp_bits = __chp_n * 8, 1 ))
    [[ $# -lt 4 ]] || (( __chp_bits = 10#$4 * 8, 1 ))
    (( __chp_z = (__chp_block - __chp_lenbytes - __chp_n - 1) % __chp_block, 1 ))
    if (( __chp_z < 0 )); then
        (( __chp_z += __chp_block, 1 ))
    fi
    if (( __chp_lenbytes == 16 )); then
        (( __chp_z += 8, 1 ))
    fi
    __chp_a+=(128 ${(s::)${(l:__chp_z::0:)}})
    for ((__chp_i = 56; __chp_i >= 0; __chp_i -= 8)); do
        __chp_a+=( $(( __chp_bits >> __chp_i & 255 )) )
    done
    set -A "$1" "${(@)__chp_a}"
    return 0
}
