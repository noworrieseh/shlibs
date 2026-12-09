# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap

# See iter.  ksh93: the keys the map has now, in the array ITER__keys (made new; never ITER__keys=(),
# which would be a compound variable), and "NAME 0 COUNT" in ITER, as iter.bash.
__data_map_iter() {
    [ $# -eq 2 ] || return 2
    shlibs.isvarname "$2" || return 2
    [ "$1" != "$2" ] || return 2     # a cursor cannot be named like its map
    data.map.ismap "$1" || return 2
    unset "${2}__keys"
    typeset -a "${2}__keys"
    eval "__dmit_n=\${#$1[@]}"
    (( __dmit_n == 0 )) || eval "${2}__keys=(\"\${!$1[@]}\")"
    eval "$2=\"\$1 0 \$__dmit_n\""
}
