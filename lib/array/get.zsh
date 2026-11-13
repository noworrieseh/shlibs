
# See get.  zsh arrays start at 1, so the index is shifted.
__array_get() {
    emulate -L zsh
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    local __array_get_n=${(P)#1} __array_get_i=$2 __array_get_v
    (( __array_get_i < 0 )) && __array_get_i=$(( __array_get_n + __array_get_i ))
    if (( __array_get_i < 0 || __array_get_i >= __array_get_n )); then
        [[ -n $3 ]] && __shlibs_retvar "$3" ""
        return 1
    fi
    __array_get_v=${${(P)1}[__array_get_i + 1]}
    __shlibs_retvar "$3" "$__array_get_v"
}
