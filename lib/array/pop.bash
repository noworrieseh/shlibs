
# array.pop NAME [OUTVAR]   remove the last element and put it in OUTVAR (or print it);
# returns 1, and leaves OUTVAR empty, when the array is empty.  The array is compacted, so
# a sparse array comes back with indexes 0..n-2.
__array_pop() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local -a __array_pop_a
    local __array_pop_n __array_pop_v
    eval "__array_pop_a=(\"\${$1[@]}\")"
    __array_pop_n=${#__array_pop_a[@]}
    if [ "$__array_pop_n" -eq 0 ]; then
        [ -n "$2" ] && __shlibs_retvar "$2" ""
        return 1
    fi
    __array_pop_v=${__array_pop_a[__array_pop_n-1]}
    unset "__array_pop_a[__array_pop_n-1]"
    eval "$1=(\"\${__array_pop_a[@]}\")"
    __shlibs_retvar "$2" "$__array_pop_v"
}
