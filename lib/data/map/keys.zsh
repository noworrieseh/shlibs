
shlibs.import data.map.ismap
# data.map.keys NAME [OUTVAR]   the keys, in OUTVAR as an array, or one per line
__data_map_keys() {
    # ${(kP)1} gives the first value instead of the keys under ksh_arrays
    setopt localoptions noksharrays
    data.map.ismap "$1" || return 2
    if [[ -n "$2" ]]; then
        shlibs.isvarname "$2" || return 2
        eval "$2=(\"\${(@kP)1}\")"
    else
        print -rl -- "${(@kP)1}"
    fi
}
