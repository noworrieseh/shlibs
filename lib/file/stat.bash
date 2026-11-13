
# Detect BSD vs GNU stat syntax once when sourced
if stat -f '%z' /dev/null >/dev/null 2>&1; then
    __SHLIBS_STAT_FLAVOR="bsd"
else
    __SHLIBS_STAT_FLAVOR="gnu"
fi

__file_stat() {
    local __field="size" __var="" __out=""
    local OPTIND=1 __opt

    while getopts ":f:v:" __opt; do
        case "$__opt" in
            f) __field="$OPTARG" ;;
            v) __var="$OPTARG" ;;
            *) return 2 ;;
        esac
    done
    shift $((OPTIND - 1))

    [[ -n "$1" && -e "$1" ]] || return 1

    if [[ "$__SHLIBS_STAT_FLAVOR" == "bsd" ]]; then
        case "$__field" in
            size)  __out="$(stat -f '%z' -- "$1")" ;;
            mtime) __out="$(stat -f '%m' -- "$1")" ;;
            atime) __out="$(stat -f '%a' -- "$1")" ;;
            ctime) __out="$(stat -f '%c' -- "$1")" ;;
            mode)  __out="$(stat -f '%Lp' -- "$1")" ;;
            uid)   __out="$(stat -f '%u' -- "$1")" ;;
            gid)   __out="$(stat -f '%g' -- "$1")" ;;
            nlink) __out="$(stat -f '%l' -- "$1")" ;;
            *)     return 2 ;;
        esac
    else
        case "$__field" in
            size)  __out="$(stat -c '%s' -- "$1")" ;;
            mtime) __out="$(stat -c '%Y' -- "$1")" ;;
            atime) __out="$(stat -c '%X' -- "$1")" ;;
            ctime) __out="$(stat -c '%Z' -- "$1")" ;;
            mode)  __out="$(stat -c '%a' -- "$1")" ;;
            uid)   __out="$(stat -c '%u' -- "$1")" ;;
            gid)   __out="$(stat -c '%g' -- "$1")" ;;
            nlink) __out="$(stat -c '%h' -- "$1")" ;;
            *)     return 2 ;;
        esac
    fi

    shlibs.retvar "$__var" "$__out"

}
