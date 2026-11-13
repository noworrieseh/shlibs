
__path_dirname() {
    local __var="" __out
    local OPTIND=1 __opt

    while getopts ":v:" __opt; do
        case "$__opt" in
            v) __var="$OPTARG" ;;
            *) return 2 ;;
        esac
    done
    shift $((OPTIND - 1))

    [[ -n "$1" ]] || return 1

    if [[ "$1" == */* ]]; then
        __out="${1:h}"
        # //a gives "//"; POSIX allows it, but make it match the other shells
        [[ "$__out" == //* && -z "${__out//\//}" ]] && __out="/"
    else
        __out="."
    fi

    shlibs.retvar "$__var" "$__out"

}
