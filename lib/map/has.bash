
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/map/has"; return; fi

shlibs.import map.ismap
__map_has()  {
    map.ismap "$1" || return 2
    [[ -n $2 ]] || return 1
    local -n __map_ref=$1
    [[ -n "${__map_ref[$2]+x}" ]]
}
