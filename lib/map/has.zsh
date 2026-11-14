
shlibs.import map.ismap
__map_has() {
    __map_ismap "$1" || return 2
    [[ -n $2 ]] || return 1
    [[ -n "${${(P)1}[$2]+x}" ]]
}
