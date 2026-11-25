shlibs.import data.array.isarray

# data.array.pop NAME [OUTVAR]   remove the last element and put it in OUTVAR (or print it);
# returns 1, and leaves OUTVAR empty, when the array is empty.  The array is compacted, so
# a sparse array comes back with indexes 0..n-2.
__data_array_pop() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    data.array.isarray "$1" || return 2
    local -a __data_array_pop_a
    local __data_array_pop_n __data_array_pop_v
    eval "__data_array_pop_a=(\"\${$1[@]}\")"
    __data_array_pop_n=${#__data_array_pop_a[@]}
    if [ "$__data_array_pop_n" -eq 0 ]; then
        [ -n "$2" ] && shlibs.retvar "$2" ""
        return 1
    fi
    __data_array_pop_v=${__data_array_pop_a[__data_array_pop_n-1]}
    unset "__data_array_pop_a[__data_array_pop_n-1]"
    eval "$1=(\"\${__data_array_pop_a[@]}\")"
    shlibs.retvar "$2" "$__data_array_pop_v"
}
