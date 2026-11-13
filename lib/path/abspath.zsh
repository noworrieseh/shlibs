
# Lexical absolute path (like the bash versions): . and .. are removed without
# resolving symlinks.  ${1:a} would resolve them, so it is not used.
__path_abspath() {
    emulate -L zsh
    [[ -n "$1" ]] || return 1

    local __p="$1" __part
    local -a __parts __stack
    [[ "$__p" == /* ]] || __p="$PWD/$__p"

    __parts=("${(@s:/:)__p}")
    for __part in "${__parts[@]}"; do
        case "$__part" in
            ''|.) ;;
            ..)   (( ${#__stack} )) && __stack[-1]=() ;;
            *)    __stack+=("$__part") ;;
        esac
    done
    __p="/${(j:/:)__stack}"

    if [[ -n "$2" ]]; then
        __shlibs_retvar "$2" "$__p" || return 2
    else
        printf '%s\n' "$__p"
    fi
}
