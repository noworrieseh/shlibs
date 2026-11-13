
__file_tail() {
    local __mode="n" __count=10 __var="" __out="" __line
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
        exec 3<"$1"
    else
        exec 3<&0
    fi

    if (( __count > 0 )); then
        if [[ "$__mode" == "n" ]]; then
            local -a __ring=()
            local -i __total=0 __start=0 __i=0 __pos=0 __has_nl=1

            while IFS= read -r __line <&3; do
                __ring[$(( __total % __count ))]="$__line"
                ((__total++))
            done

            if [[ -n "$__line" ]]; then
                __ring[$(( __total % __count ))]="$__line"
                ((__total++))
                __has_nl=0
            fi

            local -i __limit=$(( __total < __count ? __total : __count ))
            (( __total > __count )) && __start=$(( __total % __count ))

            while (( __i < __limit )); do
                __pos=$(( (__start + __i) % __count ))
                __out+="${__ring[$__pos]}"
                if (( __i < __limit - 1 || __has_nl )); then
                    __out+=$'\n'
                fi
                ((__i++))
            done
        else
            local __all
            IFS= read -r -d '' __all <&3
            __out="${__all: -$__count}"
        fi
    fi

    exec 3<&-
    shlibs.retvar "$__var" "$__out" 1

}
