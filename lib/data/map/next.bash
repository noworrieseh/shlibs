
# data.map.next ITER KEYVAR VALVAR   the next key and value of the cursor ITER (data.map.iter) into
# KEYVAR and VALVAR; status 0 got one, 1 no more (the cursor is dropped), 2 bad name or argument
# count, no such cursor, or the map was undeclared (see next).
# bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/next"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

# ITER="NAME POS COUNT" and the keys to visit are in the data.array ITER__keys (see iter.bash).
# This is the hot function of a loop, so it reads the key list and the map through namerefs instead of
# data.array.get and data.map.has (each of which checks its arguments): see "Cursors" in DESIGN.md for
# the figures.  A key that is no longer in the map is skipped; data.map.ismap is asked only then, to tell
# a deleted key from a map that is gone.
shlibs.import data.map.ismap
shlibs.import data.map.iterfree
__data_map_next() {
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" "$2" "$3" || return 2
    [ "$1" != "$2" ] && [ "$1" != "$3" ] || return 2     # a result would replace the cursor
    local -n __data_map_cur=$1
    [[ -n ${__data_map_cur-} ]] || return 2
    local __data_map_next_m=${__data_map_cur%% *} __data_map_next_s=${__data_map_cur#* } __data_map_next_i __data_map_next_n __data_map_next_k
    __data_map_next_i=${__data_map_next_s%% *}; __data_map_next_n=${__data_map_next_s#* }
    local -n __data_map_keys=${1}__keys __data_map_ref=$__data_map_next_m
    while (( __data_map_next_i < __data_map_next_n )); do
        [[ -n ${__data_map_keys[__data_map_next_i]+x} ]] || return 2
        __data_map_next_k=${__data_map_keys[__data_map_next_i]}
        __data_map_next_i=$((__data_map_next_i + 1))
        if [[ -z ${__data_map_ref[$__data_map_next_k]+x} ]]; then
            data.map.ismap "$__data_map_next_m" || return 2     # the map is gone
            continue                                            # deleted since data.map.iter
        fi
        __data_map_cur="$__data_map_next_m $__data_map_next_i $__data_map_next_n"
        printf -v "$2" '%s' "$__data_map_next_k"
        printf -v "$3" '%s' "${__data_map_ref[$__data_map_next_k]}"
        return 0
    done
    data.map.iterfree "$1"
    return 1
}
