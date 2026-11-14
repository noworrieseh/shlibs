
# map.declare NAME   create an empty map and the NAME.get, NAME.set, ... aliases.
# Status 0; 1 when NAME is already taken (any variable, even declared without a value, or a map:
# undeclare it first); 2 for a bad name.
#
# bash 4.3+ and zsh (declare.zsh sources this file): typeset -p sees every kind of variable in both.
shlibs.import map.undeclare
__map_declare() {
    shlibs.isvarname "$1" || return 2
    typeset -p "$1" >/dev/null 2>&1 && return 1
    # prefixed locals: an unprefixed one (name, item) would hide a caller's map of that name
    local __map_d_i
    typeset -gA "$1"
    for __map_d_i in "${SHLIBS_MAP_CORE[@]}"; do
        alias "$1.$__map_d_i"="__map_$__map_d_i $1"
    done
    alias "$1.undeclare"="__map_undeclare $1"
}
