# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then return 1; fi

# See set: the checks, then data.map.set_fast stores.
shlibs.import data.map.ismap data.map.set_fast
__data_map_set() {
    data.map.ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # data.map.readonly
    (( $# >= 3 && $# % 2 == 1 )) || return 2
    data.map.set_fast "$@"
}
