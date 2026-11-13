
zmodload -F zsh/mapfile b:mapfile 2>/dev/null
zmodload -F zsh/stat b:zstat 2>/dev/null
zmodload -F zsh/system b:sysread 2>/dev/null

# Fast path: memory-mapped C slicing for small files (<= 1 MB)
__file_head_mapfile() {
    local __mode="$1" __count="$2" __file="$3"
    local __data="${mapfile[$__file]}"

    if [[ "$__mode" == "n" ]]; then
        local -a __lines=( "${(@f)__data}" )
        __out="${(F)__lines[1,$__count]}"
        if [[ -n "$__out" && ( ${#__lines} -gt $__count || "$__data" == *$'\n' ) ]]; then
            __out+=$'\n'
        fi
    else
        __out="${__data[1,$__count]}"
    fi
}

# Streaming path: FD 3 incremental read for large files (> 1 MB) and stdin
__file_head_stream() {
    local __mode="$1" __count="$2" __file="$3" __line
    local -i __i=0

    if [[ -n "$__file" ]]; then
        exec 3<"$__file"
    else
        exec 3<&0
    fi

    if [[ "$__mode" == "n" ]]; then
        while (( __i < __count )) && IFS= read -r __line <&3; do
            __out+="${__line}"$'\n'
            ((__i++))
        done
        if (( __i < __count )) && [[ -n "$__line" ]]; then
            __out+="$__line"
        fi
    else
        if (( ${+builtins[sysread]} )); then
            sysread -s "$__count" -i 3 __out
        else
            IFS= read -r -k "$__count" -u 3 __out
        fi
    fi

    exec 3<&-
}

# Public dispatcher
__file_head() {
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

    if [[ -n "$1" ]]; then
        [[ -r "$1" ]] || return 1
        if (( ${+mapfile} && ${+builtins[zstat]} )); then
            zstat -A __size +size -- "$1" 2>/dev/null
        fi
    fi

    if (( __size > 0 && __size <= 1048576 )); then
        __file_head_mapfile "$__mode" "$__count" "$1"
    else
        __file_head_stream "$__mode" "$__count" "$1"
    fi

    shlibs.retvar "$__var" "$__out" 1

}
