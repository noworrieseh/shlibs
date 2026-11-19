
# data.array.remove_at NAME INDEX [OUTVAR] (see remove_at).  zsh: arrays are 1-based, so element
# INDEX is ${NAME[INDEX+1]}; the array is rebuilt from the slices before and after it in one
# assignment.
__data_array_remove_at() {
    emulate -L zsh
    shlibs.isvarname "$1" || return 2
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    [[ -z $3 ]] || shlibs.isvarname "$3" || return 2
    local __data_array_remove_at_n=${(P)#1} __data_array_remove_at_i=$2 __data_array_remove_at_v
    (( __data_array_remove_at_i < 0 )) && __data_array_remove_at_i=$(( __data_array_remove_at_n + __data_array_remove_at_i ))
    if (( __data_array_remove_at_i < 0 || __data_array_remove_at_i >= __data_array_remove_at_n )); then
        [[ -n $3 ]] && shlibs.retvar "$3" ""
        return 1
    fi
    __data_array_remove_at_v=${${(P)1}[__data_array_remove_at_i + 1]}
    eval "$1=(\"\${(@)$1[1,$__data_array_remove_at_i]}\" \"\${(@)$1[$(( __data_array_remove_at_i + 2 )),-1]}\")"
    shlibs.retvar "$3" "$__data_array_remove_at_v"
}
