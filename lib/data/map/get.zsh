# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.import data.map.ismap
__data_map_get() {
    data.map.ismap "$1" || return 2
    if [[ -n "$3" ]]; then
        shlibs.isvarname "$3" || return 2
        typeset -g "${3}=${${(P)1}[$2]}"
    else
        print -r -- "${${(P)1}[$2]}"
    fi
}
