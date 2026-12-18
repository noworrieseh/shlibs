# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# lib/log/_common.bash: the caller's name, a per-caller cache of each logger's level, (see _common
# and DESIGN.md).  Everything else is the default's.
shlibs.base

# __log_at LEVEL LABEL MESSAGE   find the caller and dispatch.  Called as caller -> __log_<level> ->
# __log_at, so the caller is FUNCNAME[2].  Code outside a function (a library's __init__, a script's
# top level) shows as "source" or "main": a library file the loader is sourcing is named by
# SHLIBS_MODULE_FILE (relative to the library), and matches rules as the library's own name
# (net/tls/__init__ is __net_tls, so net.tls=debug covers it); any other file is shown as the shell
# reports it, without rules.
# The deprecated shlibs.log is a function that calls log.debug: its frame is skipped, so the caller
# named is the code that called shlibs.log, not the wrapper.
__log_at() {
    local __log_d=2 __log_who __log_key
    [ "${FUNCNAME[2]-}" != __shlibs_log ] || __log_d=3
    __log_who=${FUNCNAME[$__log_d]-}
    case $__log_who in
        source|main|'')
            if [ -n "${SHLIBS_MODULE_FILE-}" ]; then
                __log_who=$SHLIBS_MODULE_FILE
                __log_key=${__log_who%/__init__}
                __log_key=${__log_key%.bash}
                __log_key=__${__log_key//\//_}
            else
                __log_who=${BASH_SOURCE[$__log_d]-}
                __log_key=
            fi
            ;;
        *) __log_key=$__log_who ;;
    esac
    __log_dispatch "$1" "$2" "$__log_who" "$__log_key" "$3"
}

# __log_lvl_for I KEY   logger I's level for KEY, cached in __log_c<gen>_<I><KEY> until the next parse;
# a KEY that cannot be part of a variable name is looked up every time
__log_lvl_for() {
    case $2 in
        *[!abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_]*)
            __log_lvl_find "$1" "$2"
            return
            ;;
    esac
    local __log_cv=__log_c${__log_gen}_$1$2 __log_l
    __log_l=${!__log_cv-}
    if [ -z "$__log_l" ]; then
        __log_lvl_find "$1" "$2"
        __log_l=$?
        printf -v "$__log_cv" %s "$__log_l"
    fi
    return "$__log_l"
}
