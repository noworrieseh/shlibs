
shlibs.import path.trimslash
__path_basename() {
    local __var="" __suffix="" __path __out
    local OPTIND=1 __opt

    while getopts ":s:v:" __opt; do
        case "$__opt" in
            s) __suffix="$OPTARG" ;;
            v) __var="$OPTARG" ;;
            *) return 2 ;;
        esac
    done
    shift $((OPTIND - 1))

    [[ -n "$1" ]] || return 1
    [[ -z "$__suffix" && -n "$2" ]] && __suffix="$2"

    path.trimslash "$1" __path

    if [[ "$__path" == "/" ]]; then
        __out="/"
    else
        __out="${__path##*/}"
        if [[ -n "$__suffix" && "$__out" != "$__suffix" ]]; then
            __out="${__out%"$__suffix"}"
        fi
    fi

    shlibs.retvar "$__var" "$__out"
}
