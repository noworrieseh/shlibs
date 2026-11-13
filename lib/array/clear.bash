
# array.clear NAME   remove every element, keeping the array (an absent NAME becomes an empty array)
__array_clear() {
    shlibs.isvarname "$1" || return 2
    eval "$1=()"
}
