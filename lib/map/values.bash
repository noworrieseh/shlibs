
__map_values() {
    local -n __map_ref=$1
    [[ -n "$2" ]] && { local -n __map_dest=$2; __map_dest="${__map_ref[*]}"; } || echo "${__map_ref[@]}"
}
