
# map.copy SRC DST (see copy).  bash 4.3+: key by key through namerefs.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/map/copy"; return; fi

shlibs.import map.global
shlibs.import map.ismap
__map_copy() {
    map.ismap "$1" || return 2
    shlibs.isvarname "$2" || return 2
    map.global "$2" || return
    local -n __map_c_src=$1 __map_c_dst=$2
    local __map_c_k
    for __map_c_k in "${!__map_c_src[@]}"; do
        __map_c_dst[$__map_c_k]=${__map_c_src[$__map_c_k]}
    done
}
