# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap

# See has.  ksh93: ${NAME[$KEY]+x}.
__data_map_has() {
    data.map.ismap "$1" || return 2
    [[ -n $2 ]] || return 1
    eval "[[ -n \${$1[\$2]+x} ]]"
}
