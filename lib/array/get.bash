
# array.get NAME INDEX [OUTVAR]   the element at INDEX (0 is the first; a negative INDEX counts
# from the end, -1 being the last), in OUTVAR or printed.  Returns 1 and leaves OUTVAR empty
# when INDEX is out of range, 2 for a bad name or index.
__array_get() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    local __array_get_n __array_get_i=$2 __array_get_v
    eval "__array_get_n=\${#$1[@]}"
    [ "$__array_get_i" -lt 0 ] && __array_get_i=$((__array_get_n + __array_get_i))
    if [ "$__array_get_i" -lt 0 ] || [ "$__array_get_i" -ge "$__array_get_n" ]; then
        [ -n "$3" ] && __shlibs_retvar "$3" ""
        return 1
    fi
    eval "__array_get_v=\${$1[$__array_get_i]}"
    __shlibs_retvar "$3" "$__array_get_v"
}
