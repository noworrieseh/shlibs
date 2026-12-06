# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.map.undeclare NAME...   remove each map NAME
# Status 0; 1 when any NAME is read-only (data.map.readonly); 2 for no NAME, or when any NAME is not a
# map (2 wins over 1). On a non-zero status none is removed. A NAME given twice is removed once.
#
# bash and zsh (native associative arrays; undeclare.zsh sources this file): unset the maps.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.map.ismap
__data_map_undeclare() {
    [ $# -ge 1 ] || return 2
    local __dmu_n __dmu_ro=0
    for __dmu_n in "$@"; do
        data.map.ismap "$__dmu_n" || return 2
        [[ -v ${__dmu_n}__ro ]] && __dmu_ro=1   # data.map.readonly
    done
    [ "$__dmu_ro" -eq 0 ] || return 1
    unset "$@"
    return 0
}
