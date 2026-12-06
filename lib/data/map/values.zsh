# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.import data.map.ismap data.array.fill
# data.map.values NAME [ARRAY]   the values, in ARRAY (a data.array), or one per line
__data_map_values() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    # ${(vP)1} gives the first value instead of the values under ksh_arrays
    setopt localoptions noksharrays
    data.map.ismap "$1" || return 2
    local __dmv_out=${2-}
    if [[ -n "$__dmv_out" ]]; then
        data.array.fill "$__dmv_out" "${(@vP)1}"
    else
        local __dmv_values=("${(@vP)1}")
        [ "${#__dmv_values[@]}" -eq 0 ] || print -rl -- "${__dmv_values[@]}"
    fi
}
