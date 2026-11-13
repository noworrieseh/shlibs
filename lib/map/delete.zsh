
__map_delete() {
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    unset "${1}[${2}]"

    #local name=$1
    #local key=$2
    #unset "${name}[${key}]"
}
