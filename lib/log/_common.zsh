# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# lib/log/_common.zsh: the caller's name, a per-caller cache of each logger's level, (see _common
# and DESIGN.md).  Everything else is the default's.
shlibs.base

# __log_at LEVEL LABEL MESSAGE   find the caller and dispatch.  Called as caller -> __log_<level> ->
# __log_at, so the caller is funcstack[3]: a function's name, or the path of a sourced file (a library
# file the loader is sourcing is shown as SHLIBS_MODULE_FILE, relative to the library, and matched as
# the library's own name: net/tls/__init__ is __net_tls; any other file has no rules), or nothing at a
# script's top level.
# The deprecated shlibs.log is a function that calls log.debug: its frame is skipped, so the caller
# named is the code that called shlibs.log, not the wrapper.
# noksharrays: shell.compat code may call this with ksh_arrays on, which would shift the index.
__log_at() {
    setopt localoptions noksharrays
    local __log_who=${funcstack[3]-} __log_key
    [ "$__log_who" != __shlibs_log ] || __log_who=${funcstack[4]-}
    case $__log_who in
        */*)
            if [ -n "${SHLIBS_MODULE_FILE-}" ]; then
                __log_who=$SHLIBS_MODULE_FILE
                __log_key=${__log_who%/__init__}
                __log_key=${__log_key%.zsh}
                __log_key=__${__log_key//\//_}
            else
                __log_key=
            fi
            ;;
        '') __log_key= ;;
        *) __log_key=$__log_who ;;
    esac
    __log_dispatch "$1" "$2" "$__log_who" "$__log_key" "$3"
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
