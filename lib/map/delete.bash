
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/map/delete"; return; fi

shlibs.import map.ismap
__map_delete() {
    map.ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    local -n __map_ref=$1
    unset '__map_ref[$2]'
}
