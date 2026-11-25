shlibs.import data.array.isarray

# data.array.join NAME SEPARATOR [OUTVAR]   the elements joined with SEPARATOR, in OUTVAR or printed
__data_array_join() {
    [ $# -ge 2 ] && [ $# -le 3 ] || return 2
    data.array.isarray "$1" || return 2
    local -a __data_array_join_a
    local __data_array_join_s=$2 __data_array_join_r= __data_array_join_e __data_array_join_first=1
    eval "__data_array_join_a=(\"\${$1[@]}\")"
    for __data_array_join_e in "${__data_array_join_a[@]}"; do
        if [ "$__data_array_join_first" = 1 ]; then
            __data_array_join_r=$__data_array_join_e
            __data_array_join_first=0
        else
            __data_array_join_r=$__data_array_join_r$__data_array_join_s$__data_array_join_e
        fi
    done
    shlibs.retvar "$3" "$__data_array_join_r"
}
