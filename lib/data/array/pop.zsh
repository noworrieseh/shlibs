shlibs.import data.array.isarray

# See pop.
__data_array_pop() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    emulate -L zsh
    data.array.isarray "$1" || return 2
    local __data_array_pop_v
    if (( ${(P)#1} == 0 )); then
        [[ -n $2 ]] && shlibs.retvar "$2" ""
        return 1
    fi
    __data_array_pop_v=${${(P)1}[-1]}
    eval "$1=(\"\${(@)$1[1,-2]}\")"
    shlibs.retvar "$2" "$__data_array_pop_v"
}
