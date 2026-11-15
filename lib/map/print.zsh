
# See print.  zsh: the keys of the native array; the layout is the default's.
. "${SHLIBS_LIB}/map/print"

shlibs.import map.ismap
__map_print() {
    setopt localoptions noksharrays
    (( $# >= 1 && $# <= 2 )) || return 2
    map.ismap "$1" || return 2
    [[ -z $2 ]] || shlibs.isvarname "$2" || return 2
    __map_print_emit "$1" "$2" "${(@k)${(P)1}}"
}
