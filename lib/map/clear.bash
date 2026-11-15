
# bash 4.3+ (clear.zsh sources this file): assigning () empties the whole array at once.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/map/clear"; return; fi

shlibs.import map.ismap
__map_clear() {
    map.ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    eval "$1=()"
}
