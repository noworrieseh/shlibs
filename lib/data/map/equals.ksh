# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap

# See equals.  ksh93: the key must exist, and its value is compared as text (quoted: not a pattern).
__data_map_equals() {
    (( $# == 3 )) || return 2
    data.map.ismap "$1" || return 2
    [[ -n $2 ]] || return 1
    eval "[[ -n \${$1[\$2]+x} && \${$1[\$2]} == \"\$3\" ]]"
}
