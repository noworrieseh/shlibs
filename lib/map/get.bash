
__map_get() {
    local -n __map_ref=$1
    [[ -n "$3" ]] && printf -v "$3" '%s' "${__map_ref[$2]}" || echo "${__map_ref[$2]}"
}
