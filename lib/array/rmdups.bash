
# array.rmdups NAME   remove duplicate elements in place, keeping the first of each (so the
# order is kept).  Empty strings are ordinary elements.  Quadratic, so for short lists.
__array_rmdups() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local -a __array_rmdups_a __array_rmdups_b
    local __array_rmdups_i __array_rmdups_j __array_rmdups_seen
    eval "__array_rmdups_a=(\"\${$1[@]}\")"
    for ((__array_rmdups_i=0; __array_rmdups_i<${#__array_rmdups_a[@]}; __array_rmdups_i++)); do
        __array_rmdups_seen=0
        for ((__array_rmdups_j=0; __array_rmdups_j<${#__array_rmdups_b[@]}; __array_rmdups_j++)); do
            if [[ ${__array_rmdups_b[__array_rmdups_j]} == "${__array_rmdups_a[__array_rmdups_i]}" ]]; then
                __array_rmdups_seen=1
                break
            fi
        done
        ((__array_rmdups_seen)) || __array_rmdups_b+=("${__array_rmdups_a[__array_rmdups_i]}")
    done
    eval "$1=(\"\${__array_rmdups_b[@]}\")"
}
