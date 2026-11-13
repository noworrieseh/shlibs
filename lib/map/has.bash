
__map_has()  {
    [[ -n $2 ]] || return 1
    local -n __map_ref=$1
    [[ -n "${__map_ref[$2]+x}" ]]
}
