
shlibs.import data.map.ismap
# data.map.values NAME [OUTVAR]   the values, in OUTVAR as an array (like keys), or one per line
__data_map_values() {
    setopt localoptions noksharrays
    data.map.ismap "$1" || return 2
    if [[ -n "$2" ]]; then
        shlibs.isvarname "$2" || return 2
        eval "$2=(\"\${(@vP)1}\")"
    else
        print -rl -- "${(@vP)1}"
    fi
}
