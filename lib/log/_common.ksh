# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# lib/log/_common.ksh: the caller's name and a per-caller cache of each logger's level, for ksh93 (see
# _common and DESIGN.md).  Everything else is the default's.
shlibs.base

# ksh93 has no call stack to read (no FUNCNAME, funcstack or caller): ${.sh.fun} is the running function
# and nothing above it.  So the caller names itself: the level files' .ksh variants make the alias
#     log.debug = __log_who=${.sh.fun-} __log_debug
# (aliases are text: ${.sh.fun-} is read where log.debug is written, in the caller), and __log_at reads
# __log_who.
#
# __log_at LEVEL LABEL MESSAGE   find the caller and dispatch.  The caller is __log_who: a function's name
# (a function with a `local` line runs as NAME__sk, shlibs.source's wrapper: the suffix is dropped), or
# nothing at a script's top level.  A library file the loader is sourcing runs inside __shlibs_krun: it is
# named by SHLIBS_MODULE_FILE (relative to the library), and matches rules as the library's own name
# (net/tls/__init__ is __net_tls, so net.tls=debug covers it).  Any other top-level code has no name
# and no rules.
# The prefix assignment of the alias outlives the call in ksh93, so __log_at unsets __log_who once it has
# read it: a call that did not come through the alias (a direct __log_debug) never names a stale caller
# once a line has been written.  The deprecated shlibs.log (lib/deprecated/shlibs/log.ksh) hands its
# caller's name on the same way.
__log_at() {
    local __log_w=${__log_who-} __log_key
    unset __log_who
    __log_w=${__log_w%__sk}
    case $__log_w in
        ''|__shlibs_krun)
            if [ -n "${SHLIBS_MODULE_FILE-}" ]; then
                __log_w=$SHLIBS_MODULE_FILE
                __log_key=${__log_w%/__init__}
                __log_key=${__log_key%.ksh}
                __log_key=__${__log_key//\//_}
            else
                __log_w=
                __log_key=
            fi
            ;;
        *) __log_key=$__log_w ;;
    esac
    __log_dispatch "$1" "$2" "$__log_w" "$__log_key" "$3"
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
