
__shlibs_retvar() {
    if [[ -n "$1" ]]; then
        # typeset aborts a non-interactive zsh on a bad name, so check it first
        case "$1" in
            [0-9]*|*[!A-Za-z0-9_]*) return 2 ;;
        esac
        typeset -g "$1=$2"
    elif [[ -n "$3" ]]; then
        printf '%s' "$2"
    else
        printf '%s\n' "$2"
    fi
}
