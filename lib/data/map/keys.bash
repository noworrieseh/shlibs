
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/keys"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.map.ismap
__data_map_keys() {
    data.map.ismap "$1" || return 2
    local -n __data_map_ref=$1
    if [[ -n "$2" ]]; then
        shlibs.isvarname "$2" || return 2
        local -n __data_map_dest=$2
        __data_map_dest="${!__data_map_ref[@]}"
    else
        printf '%s\n' "${!__data_map_ref[@]}"
    fi
}
