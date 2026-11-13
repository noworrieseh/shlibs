
__shlibs_retvar() {
    if [ -n "$1" ]; then
        case "$1" in
            [!a-zA-Z_]*|*[!a-zA-Z0-9_]*) return 2 ;;
        esac
        eval "$1=\"\$2\""
    elif [ -n "$3" ]; then
        printf '%s' "$2"
    else
        printf '%s\n' "$2"
    fi
}

