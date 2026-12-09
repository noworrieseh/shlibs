# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array._int

# See slice.  ksh93: the positions as slice.bash works them out, then ${SRC[@]:START:LEN} in one
# assignment (an empty slice: DST unset and declared again, never DST=()).
__data_array_slice() {
    [[ $# -eq 4 ]] || return 2
    data.array.isarray "$1" || return 2
    data.array.isarray "$4" || return 2     # DST: made by data.array.global or data.array.local
    eval "__dasl_n=\${#$1[@]}"
    __data_array_int "$2" __dasl_s; [ $? -lt 2 ] || return 2
    (( __dasl_s = (__dasl_s < 0 ? __dasl_n + __dasl_s : __dasl_s),
       __dasl_s = (__dasl_s < 0 ? 0 : __dasl_s),
       __dasl_s = (__dasl_s > __dasl_n ? __dasl_n : __dasl_s), 1 ))
    if [[ -z $3 ]]; then
        (( __dasl_l = __dasl_n - __dasl_s, 1 ))
    else
        __data_array_int "$3" __dasl_l; [ $? -lt 2 ] || return 2
        (( __dasl_l = (__dasl_l < 0 ? __dasl_n + __dasl_l - __dasl_s : __dasl_l),
           __dasl_l = (__dasl_l < 0 ? 0 : __dasl_l),
           __dasl_l = (__dasl_s + __dasl_l > __dasl_n ? __dasl_n - __dasl_s : __dasl_l), 1 ))
    fi
    if (( __dasl_l == 0 )); then
        unset "$4"
        typeset -a "$4"
        return 0
    fi
    __dasl_d=$4
    eval "set -- \"\${$1[@]:__dasl_s:__dasl_l}\""        # (SRC may be DST: expanded first)
    eval "$__dasl_d=(\"\$@\")"
}
