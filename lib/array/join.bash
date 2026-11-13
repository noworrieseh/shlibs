
# array.join NAME SEPARATOR [OUTVAR]   the elements joined with SEPARATOR, in OUTVAR or printed
__array_join() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local -a __array_join_a
    local __array_join_s=$2 __array_join_r= __array_join_e __array_join_first=1
    eval "__array_join_a=(\"\${$1[@]}\")"
    for __array_join_e in "${__array_join_a[@]}"; do
        if [ "$__array_join_first" = 1 ]; then
            __array_join_r=$__array_join_e
            __array_join_first=0
        else
            __array_join_r=$__array_join_r$__array_join_s$__array_join_e
        fi
    done
    __shlibs_retvar "$3" "$__array_join_r"
}
