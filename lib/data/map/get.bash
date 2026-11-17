
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/get"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.map.ismap
__data_map_get() {
    data.map.ismap "$1" || return 2
    local -n __data_map_ref=$1
    if [[ -n "$3" ]]; then
        shlibs.isvarname "$3" || return 2
        printf -v "$3" '%s' "${__data_map_ref[$2]}"
    else
        printf '%s\n' "${__data_map_ref[$2]}"
    fi
}
