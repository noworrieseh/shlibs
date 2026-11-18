
# lib/log/_common.bash: the caller's name, a per-caller cache of each logger's level, (see _common
# and DESIGN.md).  Everything else is the default's.
. "${SHLIBS_LIB}/log/_common"

# __log_at LEVEL LABEL MESSAGE   find the caller and dispatch.  Called as caller -> __log_<level> ->
# __log_at, so the caller is FUNCNAME[2].  Code outside a function (a library's __init__, a script's
# top level) shows as "source" or "main": name its file instead, relative to SHLIBS_LIB, and match
# rules as the library's own name (net/tls/__init__ is __net_tls, so net.tls=debug covers it).
# shlibs.log is a function that calls log.debug (lib/shlibs/log): its frame is skipped, so the caller
# is the code that called shlibs.log.
__log_at() {
    local __log_d=2 __log_who __log_key
    [ "${FUNCNAME[2]-}" != __shlibs_log ] || __log_d=3
    __log_who=${FUNCNAME[$__log_d]-}
    case $__log_who in
        source|main|'')
            __log_who=${BASH_SOURCE[$__log_d]-}
            case $__log_who in
                "$SHLIBS_LIB"/*)
                    __log_who=${__log_who#"$SHLIBS_LIB"/}
                    __log_key=${__log_who%/__init__}
                    __log_key=${__log_key%.bash}
                    __log_key=__${__log_key//\//_}
                    ;;
                *) __log_key= ;;
            esac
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
