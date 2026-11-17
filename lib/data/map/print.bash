
# See print.  bash 4.3+: the keys of the native array; the layout is the default's.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/print"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

. "${SHLIBS_LIB}/data/map/print"

shlibs.import data.map.ismap
__data_map_print() {
    (( $# >= 1 && $# <= 2 )) || return 2
    data.map.ismap "$1" || return 2
    [[ -z $2 ]] || shlibs.isvarname "$2" || return 2
    local -n __mpr_ref=$1
    __data_map_print_emit "$1" "$2" "${!__mpr_ref[@]}"
}
