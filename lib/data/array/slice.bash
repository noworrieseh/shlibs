
# See slice.  bash, bash 3 and zsh (slice.zsh sources this file): the positions come
# from __data_array_slice_range in the default file; ${SRC[@]:START:LEN} then counts from 0 in both bash
# and zsh.
. "${SHLIBS_LIB}/data/array/slice"

__data_array_slice() {
    [[ $# -eq 4 ]] || return 2
    shlibs.isvarname "$1" || return 2
    shlibs.isvarname "$4" || return 2
    local __arsl_n __arsl_s __arsl_l
    eval "__arsl_n=\${#$1[@]}"
    __data_array_slice_range "$__arsl_n" "$2" "$3" __arsl_s __arsl_l || return 2
    if [[ $__arsl_l -eq 0 ]]; then
        # zsh gives one empty word for "${unset[@]}"
        eval "$4=()"
        return 0
    fi
    eval "$4=(\"\${$1[@]:\$__arsl_s:\$__arsl_l}\")"
}
