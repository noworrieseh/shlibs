
shlibs.import map.ismap
__map_keys() {
    __map_ismap "$1" || return 2
    local -n __map_ref=$1
    if [[ -n "$2" ]]; then
        shlibs.isvarname "$2" || return 2
        local -n __map_dest=$2
        __map_dest="${!__map_ref[@]}"
    else
        printf '%s\n' "${!__map_ref[@]}"
    fi
}
