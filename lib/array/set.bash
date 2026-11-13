
# array.set NAME INDEX VALUE   store VALUE at INDEX.  INDEX may be the current length, which
# appends.  Returns 1 for an index beyond that (arrays here have no holes), 2 for a bad name or index.
__array_set() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    local __array_set_n __array_set_i=$2
    eval "__array_set_n=\${#$1[@]}"
    [ "$__array_set_i" -lt 0 ] && __array_set_i=$((__array_set_n + __array_set_i))
    if [ "$__array_set_i" -lt 0 ] || [ "$__array_set_i" -gt "$__array_set_n" ]; then
        return 1
    fi
    eval "$1[$__array_set_i]=\$3"
}
