
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/map/values"; return; fi

shlibs.import map.ismap
__map_values() {
    map.ismap "$1" || return 2
    local -n __map_ref=$1
    [[ -n "$2" ]] && { local -n __map_dest=$2; __map_dest="${__map_ref[*]}"; } || echo "${__map_ref[@]}"
}
