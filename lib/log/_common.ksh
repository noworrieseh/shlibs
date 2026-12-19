# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# lib/log/_common.ksh: the caller's name and a per-caller cache of each logger's level, for ksh93 (see
# _common and DESIGN.md).  Everything else is the default's.
shlibs.base

# ksh93 has no call stack to read (no FUNCNAME, funcstack or caller): ${.sh.fun} is the running function
# and nothing above it.  So the caller names itself: the level files' .ksh variants make the alias
#     log.debug = __log_who=${.sh.fun-} __log_debug
# (aliases are text: ${.sh.fun-} is read where log.debug is written, in the caller), and __log_caller reads
# __log_who.

# __log_caller   (see _common) the caller of __log_<level>: __log_who, which the alias set (above).  A
# function's name (a function with a `local` line runs as NAME__sk, shlibs.source's wrapper: the suffix is
# dropped), or nothing at a script's top level.  A library file the loader is sourcing runs inside
# __shlibs_krun: no name, so __log_at names it by SHLIBS_MODULE_FILE.  ksh93 does not say the file of any
# other top-level code: __log_cf stays empty.
# The prefix assignment of the alias outlives the call in ksh93, so __log_who is unset once it is read: a
# call that did not come through the alias (a direct __log_debug) never names a stale caller once a line
# has been written.  The deprecated shlibs.log (lib/deprecated/shlibs/log.ksh) hands its caller's name on
# the same way.
__log_caller() {
    __log_cn=${__log_who-}
    unset __log_who
    __log_cn=${__log_cn%__sk}
    case $__log_cn in __shlibs_krun) __log_cn= ;; esac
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
    eval "__log_l=\${$__log_cv-}"
    if [ -z "$__log_l" ]; then
        __log_lvl_find "$1" "$2"
        __log_l=$?
        eval "$__log_cv=\$__log_l"
    fi
    return "$__log_l"
}
