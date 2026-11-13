
# See shift.
__array_shift() {
    emulate -L zsh
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local __array_shift_v
    if (( ${(P)#1} == 0 )); then
        [[ -n $2 ]] && __shlibs_retvar "$2" ""
        return 1
    fi
    __array_shift_v=${${(P)1}[1]}
    eval "$1=(\"\${(@)$1[2,-1]}\")"
    __shlibs_retvar "$2" "$__array_shift_v"
}
