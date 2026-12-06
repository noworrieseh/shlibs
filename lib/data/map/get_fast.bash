# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.map.get_fast NAME KEY [OUTVAR] (see get_fast).  bash 4.3+: a nameref to the map, no checks.
# An older bash runs the portable default.
if shlibs.bashbefore 4 3; then return 1; fi

__data_map_get_fast() {
    local -n __dmgf_ref=$1
    if [[ -n $3 ]]; then
        printf -v "$3" '%s' "${__dmgf_ref[$2]}"
    else
        printf '%s\n' "${__dmgf_ref[$2]}"
    fi
}
