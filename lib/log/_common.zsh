
# lib/log/_common.zsh: the caller's name, a per-caller cache of each logger's level, (see _common
# and DESIGN.md).  Everything else is the default's.
. "${SHLIBS_LIB}/log/_common"

# __log_at LEVEL LABEL MESSAGE   find the caller and dispatch.  Called as caller -> __log_<level> ->
# __log_at, so the caller is funcstack[3]: a function's name, or the path of a sourced file (shown
# relative to SHLIBS_LIB, and matched as the library's own name: net/tls/__init__ is __net_tls), or
# nothing at a script's top level.
# shlibs.log is a function that calls log.debug (lib/shlibs/log): its frame is skipped, so the caller
# is the code that called shlibs.log.
# noksharrays: shlibs.compat code may call this with ksh_arrays on, which would shift the index.
__log_at() {
    setopt localoptions noksharrays
    local __log_who=${funcstack[3]-} __log_key
    [ "$__log_who" != __shlibs_log ] || __log_who=${funcstack[4]-}
    case $__log_who in
        "$SHLIBS_LIB"/*)
            __log_who=${__log_who#"$SHLIBS_LIB"/}
            __log_key=${__log_who%/__init__}
            __log_key=${__log_key%.zsh}
            __log_key=__${__log_key//\//_}
            ;;
        */*|'') __log_key= ;;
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
