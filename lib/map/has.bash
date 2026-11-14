
shlibs.import map.ismap
__map_has()  {
    __map_ismap "$1" || return 2
    [[ -n $2 ]] || return 1
    local -n __map_ref=$1
    [[ -n "${__map_ref[$2]+x}" ]]
}
