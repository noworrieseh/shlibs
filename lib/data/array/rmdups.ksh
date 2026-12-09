# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See rmdups.  ksh93: the elements seen go in an associative array (a global, __darm_s), so each element
# costs one lookup instead of a scan of those kept; the kept ones in a working array, then one assignment.
__data_array_rmdups() {
    [ $# -eq 1 ] || return 2
    data.array.isarray "$1" || return 2
    __darm_n=$1
    eval "set -- \"\${$1[@]}\""
    (( $# > 1 )) || return 0
    unset __darm_s __darm_r
    typeset -A __darm_s
    typeset -a __darm_r
    for __darm_v in "$@"; do                    # (an empty element is the key "", which ksh93 keeps)
        [[ -n ${__darm_s[$__darm_v]+x} ]] && continue
        __darm_s[$__darm_v]=1
        __darm_r+=("$__darm_v")
    done
    eval "$__darm_n=(\"\${__darm_r[@]}\")"
    unset __darm_s __darm_r
    return 0
}
