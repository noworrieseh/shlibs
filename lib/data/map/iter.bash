
# data.map.iter NAME ITER   start a cursor ITER over the map NAME: read it with data.map.next.
# bash 4.3+: an older bash runs the portable default instead (see iter).
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/iter"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

# A native map cannot be walked by position, so the keys are copied once into the data.array ITER__keys
# and ITER="NAME POS COUNT" says where the walk is.  data.map.next skips a key that has been deleted
# since; keys added since are not visited.  The order is the map's own (hash) order, as for keys.
#
# The key list is built with one native assignment instead of data.array.isarray, global, append and length,
# which check their arguments and cost about 200 us together in bash 5.3 (data.map.iter then took 250
# us for 50 keys, now see "Cursors" in DESIGN.md): ITER__keys is a name this function owns, so an
# old list is simply unset.  A nested loop pays this once per outer entry.
shlibs.import data.map.ismap
__data_map_iter() {
    [ $# -eq 2 ] || return 2
    shlibs.isvarname "$2" || return 2
    [ "$1" != "$2" ] || return 2     # a cursor cannot be named like its map
    data.map.ismap "$1" || return 2
    local -n __data_map_ref=$1
    local __data_map_iter_n
    unset "${2}__keys"
    eval "${2}__keys=(\"\${!__data_map_ref[@]}\"); __data_map_iter_n=\${#${2}__keys[@]}"
    printf -v "$2" '%s' "$1 0 $__data_map_iter_n"
}
