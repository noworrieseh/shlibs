# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.map.get_fast NAME KEY [OUTVAR] (see get_fast).  zsh: the map read with ${(P)1}, no checks.
__data_map_get_fast() {
    if [[ -n $3 ]]; then
        typeset -g "${3}=${${(P)1}[$2]}"
    else
        print -r -- "${${(P)1}[$2]}"
    fi
}
