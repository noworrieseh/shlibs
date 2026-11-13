
# array.shift NAME [OUTVAR]   remove the first element and put it in OUTVAR (or print it);
# returns 1, and leaves OUTVAR empty, when the array is empty.
__array_shift() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local -a __array_shift_a
    local __array_shift_v
    eval "__array_shift_a=(\"\${$1[@]}\")"
    if [ "${#__array_shift_a[@]}" -eq 0 ]; then
        [ -n "$2" ] && __shlibs_retvar "$2" ""
        return 1
    fi
    __array_shift_v=${__array_shift_a[0]}
    eval "$1=(\"\${__array_shift_a[@]:1}\")"
    __shlibs_retvar "$2" "$__array_shift_v"
}
