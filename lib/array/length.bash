
# array.length NAME [OUTVAR]   the number of elements, in OUTVAR or printed
__array_length() {
    shlibs.isvarname "$1" || return 2
    local __array_length_n
    eval "__array_length_n=\${#$1[@]}"
    __shlibs_retvar "$2" "$__array_length_n"
}
