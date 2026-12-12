# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# See replaceall.  ${~2}: zsh treats a variable as a glob pattern only when asked to.
__str_replaceall() {
    local __str_replaceall_n __str_replaceall_out __str_replaceall_pre __str_replaceall_rest
    local __str_replaceall_s
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" || return 2
    [ -n "$2" ] || return 1
    eval "__str_replaceall_s=\${$1}"
    __str_replaceall_out=
    __str_replaceall_n=0
    while :; do
        case $__str_replaceall_s in
            *${~2}*) ;;
            *) break ;;
        esac
        __str_replaceall_pre=${__str_replaceall_s%%${~2}*}
        __str_replaceall_s=${__str_replaceall_s#"$__str_replaceall_pre"}
        __str_replaceall_rest=${__str_replaceall_s##${~2}}
        __str_replaceall_out=$__str_replaceall_out$__str_replaceall_pre$3
        __str_replaceall_n=$((__str_replaceall_n + 1))
        if [ "$__str_replaceall_rest" = "$__str_replaceall_s" ]; then
            # an empty match (PATTERN is * or the like): move one character on
            [ -n "$__str_replaceall_s" ] || break
            __str_replaceall_out=$__str_replaceall_out${__str_replaceall_s%"${__str_replaceall_s#?}"}
            __str_replaceall_s=${__str_replaceall_s#?}
        else
            __str_replaceall_s=$__str_replaceall_rest
        fi
        [ -n "$__str_replaceall_s" ] || break
    done
    [ "$__str_replaceall_n" -gt 0 ] || return 1
    shell.retvar "$1" "$__str_replaceall_out$__str_replaceall_s"
}
