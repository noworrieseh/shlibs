
# array.reverse NAME   reverse the array in place
__array_reverse() {
    shlibs.isvarname "$1" || return 2
    local -a __array_reverse_a __array_reverse_b
    local __array_reverse_i
    eval "__array_reverse_a=(\"\${$1[@]}\")"
    for ((__array_reverse_i=${#__array_reverse_a[@]}-1; __array_reverse_i>=0; __array_reverse_i--)); do
        __array_reverse_b+=("${__array_reverse_a[__array_reverse_i]}")
    done
    eval "$1=(\"\${__array_reverse_b[@]}\")"
}
