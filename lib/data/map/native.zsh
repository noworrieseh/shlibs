# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.map.native MAP OUT (see native).  zsh: OUT must be an association (${(tP)2}); then all keys and
# values at once, OUT=("${(@kv)MAP}"), under noksharrays (with ksh_arrays set the expansion is not the
# pairs and the assignment fails).
shlibs.import data.map.ismap
__data_map_native() {
    [ $# -eq 2 ] || return 2
    data.map.ismap "$1" || return 2
    shlibs.isvarname "$2" || return 2
    [[ ${(tP)2} == association* ]] || return 2
    [ "$1" != "$2" ] || return 0
    setopt localoptions noksharrays
    eval "$2=(\"\${(@kv)$1}\")"
}
