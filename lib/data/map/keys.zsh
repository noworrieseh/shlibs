# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.import data.map.ismap data.array.fill
# data.map.keys NAME [OUTVAR]   the keys, in OUTVAR (a data.array), or one per line
__data_map_keys() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    # ${(kP)1} gives the first value instead of the keys under ksh_arrays
    setopt localoptions noksharrays
    data.map.ismap "$1" || return 2
    local __dmk_out=${2-}
    if [[ -n "$__dmk_out" ]]; then
        data.array.fill "$__dmk_out" "${(@kP)1}"
    else
        local __dmk_keys=("${(@kP)1}")
        [ "${#__dmk_keys[@]}" -eq 0 ] || print -rl -- "${__dmk_keys[@]}"
    fi
}
