
shlibs.import map.ismap
__map_values() {
    __map_ismap "$1" || return 2
    local -n __map_ref=$1
    [[ -n "$2" ]] && { local -n __map_dest=$2; __map_dest="${__map_ref[*]}"; } || echo "${__map_ref[@]}"
}
