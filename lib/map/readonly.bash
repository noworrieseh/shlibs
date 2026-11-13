
# map.readonly NAME   make the map NAME read-only for the rest of the shell's life (see readonly for
# what fails and how). Status 0; 1 when NAME is not a map; 2 for a bad name.
#
# bash 4.3+ and zsh (readonly.zsh sources this file): sets the marker NAME__ro that every map.* write
# checks, then typeset -gr on the marker and on the native associative array (-g: in zsh typeset -r
# in a function would make a local).
__map_readonly() {
    shlibs.isvarname "$1" || return 2
    # typeset -p prints "declare -A NAME=..." (bash) or "typeset -g -A NAME=..." (zsh): look for A
    # in the flag words before NAME, not in the value
    local __map_r_decl __map_r_word   # prefixed: typeset -p would see a local named like the map
    __map_r_decl=$(typeset -p "$1" 2>/dev/null) || return 1
    __map_r_decl=${__map_r_decl#* }
    while :; do
        __map_r_word=${__map_r_decl%% *}
        case $__map_r_word in
            -*A*) break ;;
            -*)   __map_r_decl=${__map_r_decl#* } ;;
            *)    return 1 ;;
        esac
    done
    [[ -v ${1}__ro ]] && return 0   # already read-only
    typeset -g "${1}__ro=1"
    typeset -gr "$1" "${1}__ro"
}
