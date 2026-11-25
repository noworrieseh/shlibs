
# data.array.map NAME FUNC [VALUE...]   (see map)  bash, bash 3 and zsh (map.zsh sources this file):
# the results are built in a local array and assigned at once.  __data_array_map_func, which turns a
# dotted FUNC into its function, is the default's (sourced from map).
. "${SHLIBS_LIB}/data/array/map"

__data_array_map() {
    [[ $# -ge 2 ]] || return 2
    data.array.isarray "$1" || return 2     # made by data.array.global or data.array.local
    __data_array_map_func "$2" || return 2
    local __data_array_map_n=$1 __data_array_map_g=$__data_array_map_f __data_array_map_v __data_array_map_e
    local -a __data_array_map_a
    __data_array_map_a=()
    shift 2
    for __data_array_map_e in "$@"; do
        __data_array_map_v=
        "$__data_array_map_g" "$__data_array_map_e" __data_array_map_v || return 1
        __data_array_map_a+=("$__data_array_map_v")
    done
    eval "$__data_array_map_n=(\"\${__data_array_map_a[@]}\")"
}
