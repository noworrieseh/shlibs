
# array.length NAME [OUTVAR]   the number of elements, in OUTVAR or printed
__array_length() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local __array_length_n
    eval "__array_length_n=\${#$1[@]}"
    __shlibs_retvar "$2" "$__array_length_n"
}
