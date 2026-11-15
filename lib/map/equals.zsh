
shlibs.import map.ismap
__map_equals() {
    (( $# == 3 )) || return 2
    map.ismap "$1" || return 2
    [[ -n $2 ]] || return 1
    [[ -n "${${(P)1}[$2]+x}" && "${${(P)1}[$2]}" == "$3" ]]
}
