
__shlibs_optionuse() {
    (( ${+__SHLIBS_OPT_STACK} )) || typeset -ga __SHLIBS_OPT_STACK

    local __opt __saved=""
    for __opt in "$@"; do
        if [[ -o "$__opt" ]]; then
            __saved+="setopt $__opt;"
        else
            __saved+="unsetopt $__opt;"
        fi
        setopt "$__opt" 2>/dev/null || return 1
    done

    __SHLIBS_OPT_STACK+=("$__saved")
}


# Same name as the bash version, so code shared between shells can call it.
#optionuse() { __shlibs_optionuse "$@"; }
