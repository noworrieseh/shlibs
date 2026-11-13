
# array.sort ARRAYVAR
#
# Sort the indexed array ARRAYVAR in place, in ascending byte order (the same order in
# every shell and locale: "B" before "a", "10" before "9").  Elements may hold any text,
# including spaces and newlines.  Insertion sort, so it is meant for short lists such as
# key lists.  Returns 2 for a bad ARRAYVAR name.
__array_sort() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    # LC_ALL beats LC_COLLATE; the caller's value comes back when the function returns.
    local LC_ALL=C
    local -a __array_sort_a
    local __array_sort_n __array_sort_i __array_sort_j __array_sort_v
    eval "__array_sort_a=(\"\${$1[@]}\")"
    __array_sort_n=${#__array_sort_a[@]}
    for ((__array_sort_i=1; __array_sort_i<__array_sort_n; __array_sort_i++)); do
        __array_sort_v=${__array_sort_a[__array_sort_i]}
        for ((__array_sort_j=__array_sort_i-1; __array_sort_j>=0; __array_sort_j--)); do
            [[ ${__array_sort_a[__array_sort_j]} > $__array_sort_v ]] || break
            __array_sort_a[__array_sort_j+1]=${__array_sort_a[__array_sort_j]}
        done
        __array_sort_a[__array_sort_j+1]=$__array_sort_v
    done
    eval "$1=(\"\${__array_sort_a[@]}\")"
}
