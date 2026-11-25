shlibs.import data.array.isarray
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import shlibs.isvarname math.int64

__data_bytes_fromwords() {
    data.array.isarray "$2" || return 2   # a data.array made by data.array.global or data.array.local
    [ $# -ge 2 ] || return 2
    case $1 in 4|8) ;; *) return 2 ;; esac
    shlibs.isvarname "$2" || return 2
    local __dbfw_width=$1 __dbfw_end=be __dbfw_v __dbfw_s
    local -a __dbfw_o=()
    local -n __data_bytes_fromwords_ref=$2
    case ${3:-} in
        be|le) __dbfw_end=$3; shift 3 ;;
        *) shift 2 ;;
    esac
    for __dbfw_v do
        math.int64 "$__dbfw_v" __dbfw_v || return 2
        if (( __dbfw_width == 4 )); then
            (( __dbfw_v = $__dbfw_v & 0xffffffff ))
        fi
        if [[ $__dbfw_end == be ]]; then
            for ((__dbfw_s = 8 * (__dbfw_width - 1); __dbfw_s >= 0; __dbfw_s -= 8)); do
                __dbfw_o+=("$(( ($__dbfw_v >> __dbfw_s) & 255 ))")
            done
        else
            for ((__dbfw_s = 0; __dbfw_s < 8 * __dbfw_width; __dbfw_s += 8)); do
                __dbfw_o+=("$(( ($__dbfw_v >> __dbfw_s) & 255 ))")
            done
        fi
    done
    __data_bytes_fromwords_ref=("${__dbfw_o[@]}")
}
