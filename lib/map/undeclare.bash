
# bash and zsh (native associative arrays): drop the array and its NAME.get, NAME.set, ... aliases.
shlibs.import map.ismap
__map_undeclare() {
    __map_ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    local __map_u_i   # prefixed: a local named like the map would be unset instead of the map
    unset "$1"
    for __map_u_i in get set delete keys values has equals istrue isfalse undeclare; do
        unalias "$1.$__map_u_i" 2>/dev/null
    done
    return 0
}
