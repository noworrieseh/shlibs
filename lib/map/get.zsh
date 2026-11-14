
shlibs.import map.ismap
__map_get() {
    __map_ismap "$1" || return 2
    if [[ -n "$3" ]]; then
        shlibs.isvarname "$3" || return 2
        typeset -g "${3}=${${(P)1}[$2]}"
    else
        print -r -- "${${(P)1}[$2]}"
    fi
}
