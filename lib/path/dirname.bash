
shlibs.import path.trimslash
__path_dirname() {
    local __var="" __path __out
    local OPTIND=1 __opt

    while getopts ":v:" __opt; do
        case "$__opt" in
            v) __var="$OPTARG" ;;
            *) return 2 ;;
        esac
    done
    shift $((OPTIND - 1))

    [[ -n "$1" ]] || return 1
    path.trimslash "$1" __path

    if [[ "$__path" == "/" ]]; then
        __out="/"
    elif [[ "$__path" != */* ]]; then
        __out="."
    else
        __out="${__path%/*}"
        # a//b leaves "a/": drop every trailing slash left by the split
        while [[ "$__out" == */ && "$__out" != "/" ]]; do __out="${__out%/}"; done
        [[ -z "$__out" ]] && __out="/"
    fi

    shlibs.retvar "$__var" "$__out"
}
