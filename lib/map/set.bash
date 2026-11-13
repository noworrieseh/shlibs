
__map_set() {
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    local -n __map_ref=$1
    __map_ref[$2]=$3
}
