
# See get.  zsh arrays start at 1, so the index is shifted.
__data_array_get() {
    emulate -L zsh
    shlibs.isvarname "$1" || return 2
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    local __data_array_get_n=${(P)#1} __data_array_get_i=$2 __data_array_get_v
    (( __data_array_get_i < 0 )) && __data_array_get_i=$(( __data_array_get_n + __data_array_get_i ))
    if (( __data_array_get_i < 0 || __data_array_get_i >= __data_array_get_n )); then
        [[ -n $3 ]] && shlibs.retvar "$3" ""
        return 1
    fi
    __data_array_get_v=${${(P)1}[__data_array_get_i + 1]}
    shlibs.retvar "$3" "$__data_array_get_v"
}
