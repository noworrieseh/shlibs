
__map_delete() {
    [[ -v ${1}__ro ]] && return 1   # map.readonly
    local -n __map_ref=$1
    # Single quotes: unset expands $2 itself, once.  "__map_ref[$2]" would be expanded
    # twice, which runs $(...) and backticks in the key and misses keys with quotes or ].
    unset '__map_ref[$2]'
}
