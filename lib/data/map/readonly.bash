
# data.map.readonly NAME   make the map NAME read-only for the rest of the shell's life (see readonly for
# what fails and how). Status 0; 1 when NAME is not a map; 2 for a bad name.
#
# bash 4.3+ and zsh (readonly.zsh sources this file): sets the marker NAME__ro that every data.map.* write
# checks, then typeset -gr on the marker and on the native associative array (-g: in zsh typeset -r
# in a function would make a local).
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/readonly"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.map.ismap
__data_map_readonly() {
    data.map.ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 0   # already read-only
    typeset -g "${1}__ro=1"
    typeset -gr "$1" "${1}__ro"
}
