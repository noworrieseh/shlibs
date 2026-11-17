
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/shlibs/retvar"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

__shlibs_retvar() {
    if [[ -n "$1" ]]; then
        shlibs.isvarname "$1" || return 2
        printf -v "$1" '%s' "$2"
    elif [[ -n "$3" ]]; then
        printf '%s' "$2"
    else
        printf '%s\n' "$2"
    fi
}
