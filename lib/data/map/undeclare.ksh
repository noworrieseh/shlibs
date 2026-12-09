# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap

# See undeclare.  ksh93: native maps, as undeclare.bash.
__data_map_undeclare() {
    [ $# -ge 1 ] || return 2
    __dmu_ro=0
    for __dmu_n in "$@"; do
        data.map.ismap "$__dmu_n" || return 2
        [[ -v ${__dmu_n}__ro ]] && __dmu_ro=1   # data.map.readonly
    done
    (( __dmu_ro == 0 )) || return 1
    unset "$@"
    return 0
}
