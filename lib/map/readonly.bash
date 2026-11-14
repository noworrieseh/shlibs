
# map.readonly NAME   make the map NAME read-only for the rest of the shell's life (see readonly for
# what fails and how). Status 0; 1 when NAME is not a map; 2 for a bad name.
#
# bash 4.3+ and zsh (readonly.zsh sources this file): sets the marker NAME__ro that every map.* write
# checks, then typeset -gr on the marker and on the native associative array (-g: in zsh typeset -r
# in a function would make a local).
shlibs.import map.ismap
__map_readonly() {
    __map_ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 0   # already read-only
    typeset -g "${1}__ro=1"
    typeset -gr "$1" "${1}__ro"
}
