
# data.map.set_fast NAME KEY VALUE (see set_fast).  bash 4.3+: a nameref to the map, no checks.  An
# older bash runs the portable default.
if shlibs.bashbefore 4 3; then return 1; fi

__data_map_set_fast() {
    local -n __dmsf_ref=$1
    __dmsf_ref[$2]=$3
}
