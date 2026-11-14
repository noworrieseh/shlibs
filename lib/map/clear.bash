
# bash 4.3+ (clear.zsh sources this file): assigning () empties the whole array at once.
shlibs.import map.ismap
__map_clear() {
    __map_ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    eval "$1=()"
}
