
shlibs.import map.ismap
__map_set() {
    __map_ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    local -n __map_ref=$1
    __map_ref[$2]=$3
}
