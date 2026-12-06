# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.map.iter NAME ITER   start a cursor ITER over the map NAME: read it with data.map.next.
# zsh: see iter.bash.  ITER="NAME POS COUNT", the keys to visit in the data.array ITER__keys.
# The key list is built with one native assignment, as in iter.bash.
shlibs.import data.map.ismap
__data_map_iter() {
    # ${(kP)1} gives the first value instead of the keys under ksh_arrays
    setopt localoptions noksharrays
    [ $# -eq 2 ] || return 2
    shlibs.isvarname "$2" || return 2
    [ "$1" != "$2" ] || return 2     # a cursor cannot be named like its map
    data.map.ismap "$1" || return 2
    local __data_map_iter_n
    unset "${2}__keys"
    eval "typeset -ga ${2}__keys; ${2}__keys=(\"\${(@kP)1}\"); __data_map_iter_n=\${#${2}__keys[@]}"
    typeset -g "${2}=$1 0 $__data_map_iter_n"
}
