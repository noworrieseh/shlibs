
# array.reverse NAME   reverse the array in place
__array_reverse() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local -a __array_reverse_a __array_reverse_b
    local __array_reverse_i
    eval "__array_reverse_a=(\"\${$1[@]}\")"
    for ((__array_reverse_i=${#__array_reverse_a[@]}-1; __array_reverse_i>=0; __array_reverse_i--)); do
        __array_reverse_b+=("${__array_reverse_a[__array_reverse_i]}")
    done
    eval "$1=(\"\${__array_reverse_b[@]}\")"
}
