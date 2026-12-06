# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.map.next ITER KEYVAR VALVAR   the next key and value of the cursor ITER (data.map.iter) into
# KEYVAR and VALVAR; status 0 got one, 1 no more (the cursor is dropped), 2 bad name or argument
# count, no such cursor, or the map was undeclared (see next).
# zsh: see next.bash (the same reasons for reading the key list and the map directly).  The value is
# read as data.map.get.zsh reads it.
shlibs.import data.map.ismap
shlibs.import data.map.iterfree
__data_map_next() {
    setopt localoptions noksharrays
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" "$2" "$3" || return 2
    [ "$1" != "$2" ] && [ "$1" != "$3" ] || return 2     # a result would replace the cursor
    local __data_map_next_s=${(P)1} __data_map_next_m __data_map_next_i __data_map_next_n __data_map_next_k
    [[ -n $__data_map_next_s ]] || return 2
    __data_map_next_m=${__data_map_next_s%% *}; __data_map_next_s=${__data_map_next_s#* }
    __data_map_next_i=${__data_map_next_s%% *}; __data_map_next_n=${__data_map_next_s#* }
    local __data_map_next_kn=${1}__keys
    while (( __data_map_next_i < __data_map_next_n )); do
        [[ -n ${${(P)__data_map_next_kn}[__data_map_next_i + 1]+x} ]] || return 2
        __data_map_next_k=${${(P)__data_map_next_kn}[__data_map_next_i + 1]}
        __data_map_next_i=$((__data_map_next_i + 1))
        if [[ -z ${${(P)__data_map_next_m}[$__data_map_next_k]+x} ]]; then
            data.map.ismap "$__data_map_next_m" || return 2     # the map is gone
            continue                                            # deleted since data.map.iter
        fi
        typeset -g "${1}=$__data_map_next_m $__data_map_next_i $__data_map_next_n"
        typeset -g "${2}=$__data_map_next_k"
        typeset -g "${3}=${${(P)__data_map_next_m}[$__data_map_next_k]}"
        return 0
    done
    data.map.iterfree "$1"
    return 1
}
