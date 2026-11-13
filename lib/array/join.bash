
# array.join NAME SEPARATOR [OUTVAR]   the elements joined with SEPARATOR, in OUTVAR or printed
__array_join() {
    shlibs.isvarname "$1" || return 2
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
