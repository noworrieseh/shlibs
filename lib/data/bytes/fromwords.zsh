shlibs.import data.array.isarray
shlibs.import shlibs.isvarname math.int64

__data_bytes_fromwords() {
    data.array.isarray "$2" || return 2   # a data.array made by data.array.global or data.array.local
    [[ $# -ge 2 ]] || return 2
    case $1 in 4|8) ;; *) return 2 ;; esac
    shlibs.isvarname "$2" || return 2
    setopt localoptions noksharrays cprecedences
    local __dbfw_width=$1 __dbfw_out=$2 __dbfw_end=be __dbfw_v __dbfw_s
    local -a __dbfw_o=()
    case ${3:-} in
        be|le) __dbfw_end=$3; shift 3 ;;
        *) shift 2 ;;
    esac
    for __dbfw_v do
        math.int64 "$__dbfw_v" __dbfw_v || return 2
        if (( __dbfw_width == 4 )); then
            (( __dbfw_v = ($__dbfw_v) & 0xffffffff ))
        fi
        if [[ $__dbfw_end == be ]]; then
            for (( __dbfw_s = 8 * (__dbfw_width - 1); __dbfw_s >= 0; __dbfw_s -= 8 )); do
                __dbfw_o+=( $(( ($__dbfw_v >> __dbfw_s) & 255 )) )
            done
        else
            for (( __dbfw_s = 0; __dbfw_s < 8 * __dbfw_width; __dbfw_s += 8 )); do
                __dbfw_o+=( $(( ($__dbfw_v >> __dbfw_s) & 255 )) )
            done
        fi
    done
    set -A "$__dbfw_out" "${__dbfw_o[@]}"
}
