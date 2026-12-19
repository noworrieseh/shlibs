# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# lib/log/_common.zsh: the caller's name, a per-caller cache of each logger's level, (see _common
# and DESIGN.md).  Everything else is the default's.
shlibs.base

# __log_caller   (see _common) the caller of __log_<level>.  Called as caller -> __log_<level> -> __log_at ->
# __log_caller, so the caller is funcstack[4]: a function's name, or the path of a sourced file (no name:
# __log_cf is that path), or nothing at a script's top level.
# The deprecated shlibs.log is a function that calls log.debug: its frame is skipped, so the caller
# named is the code that called shlibs.log, not the wrapper.
# noksharrays: shell.compat code may call this with ksh_arrays on, which would shift the index.
__log_caller() {
    setopt localoptions noksharrays
    __log_cn=${funcstack[4]-}
    [ "$__log_cn" != __shlibs_log ] || __log_cn=${funcstack[5]-}
    case $__log_cn in
        */*) __log_cf=$__log_cn __log_cn= ;;
    esac
    return 0
}

# __log_lvl_for I KEY   logger I's level for KEY, cached in __log_c<gen>_<I><KEY> until the next parse;
# a KEY that cannot be part of a variable name ("(eval)") is looked up every time
__log_lvl_for() {
    case $2 in
        *[!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_]*)
            __log_lvl_find "$1" "$2"
            return
            ;;
    esac
    local __log_cv=__log_c${__log_gen}_$1$2 __log_l
    __log_l=${(P)__log_cv-}
    if [ -z "$__log_l" ]; then
        __log_lvl_find "$1" "$2"
        __log_l=$?
        typeset -g "$__log_cv=$__log_l"
    fi
    return "$__log_l"
}
