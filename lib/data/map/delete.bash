
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/delete"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.map.ismap
__data_map_delete() {
    data.map.ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # data.map.readonly
    local -n __data_map_ref=$1
    unset '__data_map_ref[$2]'
}
