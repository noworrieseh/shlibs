
# map.keys NAME [OUTVAR]   the keys, in OUTVAR as an array, or one per line
__map_keys() {
    # ${(kP)1} gives the first value instead of the keys under ksh_arrays
    setopt localoptions noksharrays
    if [[ -n "$2" ]]; then
        case $2 in [0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
        eval "$2=(\"\${(@kP)1}\")"
    else
        print -rl -- "${(@kP)1}"
    fi
}
