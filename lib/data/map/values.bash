# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/values"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.map.ismap data.array.fill
__data_map_values() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    data.map.ismap "$1" || return 2
    local -n __data_map_ref=$1
    local __data_map_out=${2-}
    if [[ -n "$__data_map_out" ]]; then
        data.array.fill "$__data_map_out" "${__data_map_ref[@]}"
    elif [ "${#__data_map_ref[@]}" -gt 0 ]; then
        printf '%s\n' "${__data_map_ref[@]}"
    fi
}
