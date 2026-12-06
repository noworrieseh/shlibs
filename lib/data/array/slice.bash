# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See slice.  bash, bash 3 and zsh (slice.zsh sources this file): the positions are worked out here
# with one arithmetic command each, and ${SRC[@]:START:LEN} then counts from 0 in both bash and zsh.
shlibs.base

__data_array_slice() {
    [[ $# -eq 4 ]] || return 2
    data.array.isarray "$1" || return 2
    data.array.isarray "$4" || return 2     # DST: made by data.array.global or data.array.local
    local __arsl_n __arsl_s __arsl_l
    eval "__arsl_n=\${#$1[@]}"
    __data_array_int "$2" __arsl_s; [ $? -lt 2 ] || return 2
    (( __arsl_s = (__arsl_s < 0 ? __arsl_n + __arsl_s : __arsl_s),
       __arsl_s = (__arsl_s < 0 ? 0 : __arsl_s),
       __arsl_s = (__arsl_s > __arsl_n ? __arsl_n : __arsl_s), 1 ))
    if [[ -z $3 ]]; then
        (( __arsl_l = __arsl_n - __arsl_s, 1 ))
    else
        __data_array_int "$3" __arsl_l; [ $? -lt 2 ] || return 2
        (( __arsl_l = (__arsl_l < 0 ? __arsl_n + __arsl_l - __arsl_s : __arsl_l),
           __arsl_l = (__arsl_l < 0 ? 0 : __arsl_l),
           __arsl_l = (__arsl_s + __arsl_l > __arsl_n ? __arsl_n - __arsl_s : __arsl_l), 1 ))
    fi
    if (( __arsl_l == 0 )); then
        # zsh gives one empty word for "${unset[@]}"
        eval "$4=()"
        return 0
    fi
    eval "$4=(\"\${$1[@]:\$__arsl_s:\$__arsl_l}\")"
}
