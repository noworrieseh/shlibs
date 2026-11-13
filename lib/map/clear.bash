
# bash 4.3+: assigning () empties the whole array at once.
__map_clear() {
    shlibs.isvarname "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    eval "$1=()"
}
