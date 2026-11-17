
# data.map.global NAME (see global).  bash 4.3+ and zsh (global.zsh sources this file): typeset -p sees
# every kind of variable in both, and typeset -gA makes the associative array global.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/global"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

__data_map_global() {
    shlibs.isvarname "$1" || return 2
    typeset -p "$1" >/dev/null 2>&1 && return 1
    typeset -gA "$1"
}
