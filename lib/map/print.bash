
# See print.  bash 4.3+: the keys of the native array; the layout is the default's.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/map/print"; return; fi

. "${SHLIBS_LIB}/map/print"

shlibs.import map.ismap
__map_print() {
    (( $# >= 1 && $# <= 2 )) || return 2
    map.ismap "$1" || return 2
    [[ -z $2 ]] || shlibs.isvarname "$2" || return 2
    local -n __mpr_ref=$1
    __map_print_emit "$1" "$2" "${!__mpr_ref[@]}"
}
