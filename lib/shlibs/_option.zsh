# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# __shlibs_option_push ON OPT... (see _option).  zsh: setopt names; the stack is the array
# __SHLIBS_OPT_STACK.
__shlibs_option_push() {
    (( ${+__SHLIBS_OPT_STACK} )) || typeset -ga __SHLIBS_OPT_STACK

    local __sop_on=$1 __sop_opt __sop_saved=""
    shift
    for __sop_opt in "$@"; do
        if [[ -o "$__sop_opt" ]]; then
            __sop_saved+="setopt $__sop_opt;"
        else
            __sop_saved+="unsetopt $__sop_opt;"
        fi
        if [[ $__sop_on == 1 ]]; then
            setopt "$__sop_opt" 2>/dev/null || { eval "$__sop_saved"; return 1; }
        else
            unsetopt "$__sop_opt" 2>/dev/null || { eval "$__sop_saved"; return 1; }
        fi
    done

    __SHLIBS_OPT_STACK+=("$__sop_saved")
}
