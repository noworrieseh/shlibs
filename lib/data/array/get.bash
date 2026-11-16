
# data.array.get NAME INDEX [OUTVAR]   the element at INDEX (0 is the first; a negative INDEX counts
# from the end, -1 being the last), in OUTVAR or printed.  Returns 1 and leaves OUTVAR empty
# when INDEX is out of range, 2 for a bad name or index.
__data_array_get() {
    shlibs.isvarname "$1" || return 2
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    local __data_array_get_n __data_array_get_i=$2 __data_array_get_v
    eval "__data_array_get_n=\${#$1[@]}"
    [ "$__data_array_get_i" -lt 0 ] && __data_array_get_i=$((__data_array_get_n + __data_array_get_i))
    if [ "$__data_array_get_i" -lt 0 ] || [ "$__data_array_get_i" -ge "$__data_array_get_n" ]; then
        [ -n "$3" ] && shlibs.retvar "$3" ""
        return 1
    fi
    eval "__data_array_get_v=\${$1[$__data_array_get_i]}"
    shlibs.retvar "$3" "$__data_array_get_v"
}
