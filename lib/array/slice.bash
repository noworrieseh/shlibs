
# See slice.  bash, bash 3 and zsh (slice.bash3 and slice.zsh source this file): the positions come
# from __array_slice_range in the default file; ${SRC[@]:START:LEN} then counts from 0 in both bash
# and zsh.
. "${SHLIBS_LIB}/array/slice"

__array_slice() {
    [[ $# -eq 4 ]] || return 2
    shlibs.isvarname "$1" || return 2
    shlibs.isvarname "$4" || return 2
    local __ar_sn __ar_ss __ar_sl __ar_sv
    eval "__ar_sn=\${#$1[@]}"
    __array_slice_range "$__ar_sn" "$2" "$3" || return 2
    if [[ $__ar_sl -eq 0 ]]; then
        # zsh gives one empty word for "${unset[@]}"
        eval "$4=()"
        return 0
    fi
    eval "$4=(\"\${$1[@]:\$__ar_ss:\$__ar_sl}\")"
}
