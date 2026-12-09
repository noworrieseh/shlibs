# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# See map.  The default gives __data_array_map_func (each, io.each and others use it); this replaces
# __data_array_map with ksh93 arrays.  FUNC may call data.array.map itself, so the working array is
# named after NAME (as in the default) and the other working values are locals.  NAME is replaced in one
# assignment once every VALUE is mapped (none: unset and declared again, never NAME=()).
__data_array_map() {
    [ $# -ge 2 ] || return 2
    data.array.isarray "$1" || return 2
    __data_array_map_func "$2" || return 2
    local __arm_name=$1 __arm_f=$__data_array_map_f __arm_t=__data_array_map_t_$1 __arm_v __arm_e
    shift 2
    unset "$__arm_t"
    typeset -a "$__arm_t"
    for __arm_e in "$@"; do
        __arm_v=
        "$__arm_f" "$__arm_e" __arm_v || { unset "$__arm_t"; return 1; }
        eval "$__arm_t+=(\"\$__arm_v\")"
    done
    unset "$__arm_name"
    typeset -a "$__arm_name"
    eval "(( \${#$__arm_t[@]} == 0 )) || $__arm_name=(\"\${$__arm_t[@]}\")"
    unset "$__arm_t"
    return 0
}
