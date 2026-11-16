
# data.array.set NAME INDEX VALUE   store VALUE at INDEX.  INDEX may be the current length, which
# appends.  Returns 1 for an index beyond that (arrays here have no holes), 2 for a bad name or index.
__data_array_set() {
    shlibs.isvarname "$1" || return 2
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    local __data_array_set_n __data_array_set_i=$2
    eval "__data_array_set_n=\${#$1[@]}"
    [ "$__data_array_set_i" -lt 0 ] && __data_array_set_i=$((__data_array_set_n + __data_array_set_i))
    if [ "$__data_array_set_i" -lt 0 ] || [ "$__data_array_set_i" -gt "$__data_array_set_n" ]; then
        return 1
    fi
    eval "$1[$__data_array_set_i]=\$3"
}
