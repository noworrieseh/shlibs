
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/equals"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.map.ismap
__data_map_equals() {
    (( $# == 3 )) || return 2
    data.map.ismap "$1" || return 2
    [[ -n $2 ]] || return 1
    local -n __data_map_ref=$1
    [[ -n "${__data_map_ref[$2]+x}" && "${__data_map_ref[$2]}" == "$3" ]]
}
