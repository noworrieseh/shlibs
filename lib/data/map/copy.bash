
# data.map.copy SRC DST (see copy).  bash 4.3+: key by key through namerefs.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/copy"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.map.global
shlibs.import data.map.ismap
__data_map_copy() {
    data.map.ismap "$1" || return 2
    shlibs.isvarname "$2" || return 2
    data.map.global "$2" || return
    local -n __data_map_c_src=$1 __data_map_c_dst=$2
    local __data_map_c_k
    for __data_map_c_k in "${!__data_map_c_src[@]}"; do
        __data_map_c_dst[$__data_map_c_k]=${__data_map_c_src[$__data_map_c_k]}
    done
}
