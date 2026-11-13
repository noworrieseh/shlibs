
# map.values NAME [OUTVAR]   the values, in OUTVAR as an array (like keys), or one per line
__map_values() {
    setopt localoptions noksharrays
    if [[ -n "$2" ]]; then
        case $2 in [0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
        eval "$2=(\"\${(@vP)1}\")"
    else
        print -rl -- "${(@vP)1}"
    fi
}
