
# map.copy SRC DST   copy the map SRC into a new map DST (see copy for the contract).
# bash 4.3+: through namerefs, one key at a time (each key is expanded once).
shlibs.import map.declare
__map_copy() {
    shlibs.isvarname "$1" || return 2
    shlibs.isvarname "$2" || return 2
    typeset -p "$1" >/dev/null 2>&1 || return 1
    __map_declare "$2" || return
    local -n __map_c_src=$1 __map_c_dst=$2
    local __map_c_k
    for __map_c_k in "${!__map_c_src[@]}"; do
        __map_c_dst[$__map_c_k]=${__map_c_src[$__map_c_k]}
    done
}
