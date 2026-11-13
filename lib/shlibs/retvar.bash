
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

