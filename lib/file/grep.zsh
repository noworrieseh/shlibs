
__file_grep() {
    local __icase=0 __invert=0 __quiet=0 __count_mode=0 __linenum=0 __fixed=0
    local __var="" __out="" __line __pattern
    local -i __matches=0 __lno=0 __matched=0
    local OPTIND=1 __opt

    while getopts ":iVqcnFv:" __opt; do
        case "$__opt" in
            i) __icase=1 ;;
            V) __invert=1 ;;
            q) __quiet=1 ;;
            c) __count_mode=1 ;;
            n) __linenum=1 ;;
            F) __fixed=1 ;;
            v) __var="$OPTARG" ;;
            *) return 2 ;;
        esac
    done
    shift $((OPTIND - 1))

    [[ -n "$1" ]] || return 2
    __pattern="$1"
    shift

    if [[ -n "$1" ]]; then
        [[ -r "$1" ]] || return 2
        exec 3<"$1"
    else
        exec 3<&0
    fi

    # -i: zsh has no nocasematch for == patterns, so compare lower-cased text
    # (regexes use the case_match option, scoped to this function)
    (( __icase )) && setopt localoptions nocasematch
    (( __icase && __fixed )) && __pattern=${(L)__pattern}

    while IFS= read -r __line || [[ -n "$__line" ]]; do
        ((__lno++))
        __matched=0

        if (( __fixed )); then
            if (( __icase )); then
                [[ "${(L)__line}" == *"$__pattern"* ]] && __matched=1
            else
                [[ "$__line" == *"$__pattern"* ]] && __matched=1
            fi
        else
            [[ "$__line" =~ $__pattern ]] && __matched=1
        fi

        (( __invert )) && __matched=$(( 1 - __matched ))

        if (( __matched )); then
            ((__matches++))
            if (( __quiet )); then
                exec 3<&-
                return 0
            fi
            if (( ! __count_mode )); then
                (( __linenum )) && __out+="${__lno}:"
                __out+="${__line}"$'\n'
            fi
        fi
    done <&3

    exec 3<&-

    if (( __count_mode )); then
        __out="$__matches"
        shlibs.retvar "$__var" "$__out"
    else
        shlibs.retvar "$__var" "$__out" 1
    fi

    (( __matches > 0 ))
}
