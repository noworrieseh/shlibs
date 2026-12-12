# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.map.native MAP OUT (see native).  bash 4.3+: OUT, reached through a nameref, must be an associative
# array: ${OUT@a} shows A (bash 4.4+), else declare -p in a subshell settles it (bash 4.3, which has no
# @a; an empty one in 4.4, which loses its flags; and a refusal).  Then OUT=() and key by key.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.map.ismap
__data_map_native() {
    [ $# -eq 2 ] || return 2
    data.map.ismap "$1" || return 2
    shlibs.isvarname "$2" || return 2
    [ "$1" != "$2" ] || return 0
    local -n __data_map_n_src=$1 __data_map_n_dst=$2
    local __data_map_n_k
    if shlibs.bashbefore 4 4 || [[ ${__data_map_n_dst@a} != *A* ]]; then
        [[ $(declare -p "$2" 2>/dev/null) == 'declare -A'* ]] || return 2
    fi
    __data_map_n_dst=()
    for __data_map_n_k in "${!__data_map_n_src[@]}"; do
        __data_map_n_dst[$__data_map_n_k]=${__data_map_n_src[$__data_map_n_k]}
    done
}
