
__file_head() {
    local __mode="n" __count=10 __var="" __line __out="" __i=0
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

    # Open file on FD 3 if provided, otherwise read from stdin (FD 0)
    if [[ -n "$1" ]]; then
        [[ -r "$1" ]] || return 1
        exec 3<"$1"
    else
        exec 3<&0
    fi

    if [[ "$__mode" == "n" ]]; then
        while (( __i < __count )) && IFS= read -r __line <&3; do
            __out+="${__line}"$'\n'
            ((__i++))
        done
        # Handle files whose final line lacks a trailing newline
        if (( __i < __count )) && [[ -n "$__line" ]]; then
            __out+="$__line"
        fi
    else
        # Read exact byte/character count (-c)
        IFS= read -r -n "$__count" -d '' __out <&3
    fi

    exec 3<&-
    shlibs.retvar "$__var" "$__out" 1

}
