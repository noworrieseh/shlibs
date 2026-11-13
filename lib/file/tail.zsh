
zmodload -F zsh/mapfile b:mapfile 2>/dev/null
zmodload -F zsh/stat b:zstat 2>/dev/null
zmodload -F zsh/system b:sysread b:sysseek 2>/dev/null

__file_tail_mapfile() {
    local __mode="$1" __count="$2" __file="$3"
    local __data="${mapfile[$__file]}"

    if [[ "$__mode" == "n" ]]; then
        local -a __lines=( "${(@f)__data}" )
        # Remove empty trailing element caused by final newline before slicing
        [[ "$__data" == *$'\n' ]] && __lines[-1]=()
        __out="${(F)__lines[-$__count,-1]}"
        [[ -n "$__out" && "$__data" == *$'\n' ]] && __out+=$'\n'
    else
        __out="${__data[-$__count,-1]}"
    fi
}

__file_tail_stream() {
    local __mode="$1" __count="$2" __file="$3" __size="$4" __line
    local -a __buf=()

    if [[ "$__mode" == "c" && -n "$__file" && $__size -gt 0 && ${+builtins[sysseek]} -eq 1 ]]; then
        local -i __offset=$(( __size - __count ))
        (( __offset < 0 )) && __offset=0
        exec 3<"$__file"
        sysseek -u 3 -w start "$__offset"
        sysread -s "$__count" -i 3 __out
        exec 3<&-
        return 0
    fi

    if [[ -n "$__file" ]]; then
        exec 3<"$__file"
    else
        exec 3<&0
    fi

    if [[ "$__mode" == "n" ]]; then
        while IFS= read -r __line <&3; do
            __buf+=("$__line")
            (( ${#__buf} > __count )) && __buf[1]=()
        done
        if [[ -n "$__line" ]]; then
            __buf+=("$__line")
            (( ${#__buf} > __count )) && __buf[1]=()
            __out="${(F)__buf}"
        else
            __out="${(F)__buf}"
            [[ -n "$__out" ]] && __out+=$'\n'
        fi
    else
        local __all="$(<&3)"
        __out="${__all[-$__count,-1]}"
    fi

    exec 3<&-
}

__file_tail() {
    local __mode="n" __count=10 __var="" __out=""
    local -i __size=0
    local OPTIND=1 __opt

    while getopts ":n:c:v:" __opt; do
        case "$__opt" in
            n) __mode="n"; __count="$OPTARG" ;;
            c) __mode="c"; __count="$OPTARG" ;;
            v) __var="$OPTARG" ;;
            *) return 2 ;;
        esac
    done
    shift $((OPTIND - 1))

    (( __count <= 0 )) && { [[ -n "$__var" ]] && __shlibs_retvar "$__var" ""; return 0; }

    if [[ -n "$1" ]]; then
        [[ -r "$1" ]] || return 1
        (( ${+builtins[zstat]} )) && zstat -A __size +size -- "$1" 2>/dev/null
    fi

    if (( ${+mapfile} && __size > 0 && __size <= 1048576 )); then
        __file_tail_mapfile "$__mode" "$__count" "$1"
    else
        __file_tail_stream "$__mode" "$__count" "$1" "$__size"
    fi

    shlibs.retvar "$__var" "$__out" 1

}
