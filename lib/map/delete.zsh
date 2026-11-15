
shlibs.import map.ismap
__map_delete() {
    map.ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    unset "${1}[${2}]"
}
