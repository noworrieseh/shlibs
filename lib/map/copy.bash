
# map.copy SRC DST (see copy).  bash 4.3+: key by key through namerefs.
shlibs.import map.declare
shlibs.import map.ismap
__map_copy() {
    __map_ismap "$1" || return 2
    shlibs.isvarname "$2" || return 2
    __map_declare "$2" || return
    local -n __map_c_src=$1 __map_c_dst=$2
    local __map_c_k
    for __map_c_k in "${!__map_c_src[@]}"; do
        __map_c_dst[$__map_c_k]=${__map_c_src[$__map_c_k]}
    done
}
