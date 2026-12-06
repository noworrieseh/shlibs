# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See set: the checks, then data.map.set_fast stores.
shlibs.import data.map.ismap data.map.set_fast
__data_map_set() {
    data.map.ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # data.map.readonly
    (( $# >= 3 && $# % 2 == 1 )) || return 2
    data.map.set_fast "$@"
}
