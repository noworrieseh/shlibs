
shlibs.import map.ismap
__map_get() {
    __map_ismap "$1" || return 2
    local -n __map_ref=$1
    if [[ -n "$3" ]]; then
        shlibs.isvarname "$3" || return 2
        printf -v "$3" '%s' "${__map_ref[$2]}"
    else
        printf '%s\n' "${__map_ref[$2]}"
    fi
}
