# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# lib/log/_common.bash: the caller's name, a per-caller cache of each logger's level, (see _common
# and DESIGN.md).  Everything else is the default's.
shlibs.base

# __log_caller   (see _common) the caller of __log_<level>.  Called as caller -> __log_<level> -> __log_at ->
# __log_caller, so the caller is FUNCNAME[3].  Code outside a function (a library's __init__, a script's
# top level) shows as "source" or "main": it has no name, and __log_cf is the file BASH_SOURCE reports.
# The deprecated shlibs.log is a function that calls log.debug: its frame is skipped, so the caller
# named is the code that called shlibs.log, not the wrapper.
__log_caller() {
    local __log_d=3
    [ "${FUNCNAME[3]-}" != __shlibs_log ] || __log_d=4
    __log_cn=${FUNCNAME[$__log_d]-}
    case $__log_cn in source|main) __log_cn= ;; esac
    [ -n "$__log_cn" ] || __log_cf=${BASH_SOURCE[$__log_d]-}
    return 0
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
