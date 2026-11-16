
# See shift.
__data_array_shift() {
    emulate -L zsh
    shlibs.isvarname "$1" || return 2
    local __data_array_shift_v
    if (( ${(P)#1} == 0 )); then
        [[ -n $2 ]] && shlibs.retvar "$2" ""
        return 1
    fi
    __data_array_shift_v=${${(P)1}[1]}
    eval "$1=(\"\${(@)$1[2,-1]}\")"
    shlibs.retvar "$2" "$__data_array_shift_v"
}
