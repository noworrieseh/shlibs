# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# __shlibs_option_push ON OPT... (see _option).  bash: shopt names and set -o names; the stack is the
# array __SHLIBS_OPT_STACK.  No subshells: this runs on hot paths such as fs.path.trimslash.
__shlibs_option_push() {
    declare -p __SHLIBS_OPT_STACK >/dev/null 2>&1 || __SHLIBS_OPT_STACK=()

    local __sop_on=$1 __sop_opt __sop_saved=""
    shift
    for __sop_opt in "$@"; do
        if shopt -q "$__sop_opt" 2>/dev/null; then
            __sop_saved+="shopt -s $__sop_opt;"                 # a shopt option, on
            [[ $__sop_on == 1 ]] || shopt -u "$__sop_opt"
        elif shopt -u "$__sop_opt" 2>/dev/null; then
            __sop_saved+="shopt -u $__sop_opt;"                 # a shopt option, off (shopt -u: still off)
            [[ $__sop_on == 0 ]] || shopt -s "$__sop_opt"
        else
            # not a shopt option: try set -o
            if [[ -o "$__sop_opt" ]]; then
                __sop_saved+="set -o $__sop_opt;"
            else
                __sop_saved+="set +o $__sop_opt;"
            fi
            if [[ $__sop_on == 1 ]]; then
                set -o "$__sop_opt" 2>/dev/null || { eval "$__sop_saved"; return 1; }
            else
                set +o "$__sop_opt" 2>/dev/null || { eval "$__sop_saved"; return 1; }
            fi
        fi
    done

    __SHLIBS_OPT_STACK+=("$__sop_saved")
}
