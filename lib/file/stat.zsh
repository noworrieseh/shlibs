

zmodload -F zsh/stat b:zstat 2>/dev/null

__file_stat() {
    local __field="size" __var="" __val=""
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

    if [[ "$__field" == "mode" ]]; then
        zstat -A __val +mode -- "$1" 2>/dev/null || return 2
        printf -v __val '%o' $(( ${__val[@]} & 8#7777 ))
    else
        zstat -A __val "+$__field" -- "$1" 2>/dev/null || return 2
    fi

    shlibs.retvar "$__var" "$__val"

}
