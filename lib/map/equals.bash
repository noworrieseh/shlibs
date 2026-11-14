
__map_equals() {
    (( $# == 3 )) || return 2
    shlibs.isvarname "$1" || return 2
    [[ -n $2 ]] || return 1
    local -n __map_ref=$1
    [[ -n "${__map_ref[$2]+x}" && "${__map_ref[$2]}" == "$3" ]]
}
