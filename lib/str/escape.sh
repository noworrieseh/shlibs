# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# str.escape STRING [OUTVAR] for the sh target (dash).
#
# Same as the default, except `^` is left alone.  In dash a backslash before `^` in a pattern that
# comes from a variable is kept as a literal backslash, so `\^x` does not match `^x`.  `^` is not a
# glob character in dash, and unescaped it matches itself.  bash and zsh keep the default, which
# escapes `^` for shells whose extended globbing gives it a meaning.
__str_escape() {
    local __str_escape_out __str_escape_p __str_escape_s
    __str_escape_s=$1
    __str_escape_out=
    while :; do
        case $__str_escape_s in
            *[]\[\\\*\?\(\)\|\<\>\#\~\!]*)
                __str_escape_p=${__str_escape_s%%[]\[\\\*\?\(\)\|\<\>\#\~\!]*}
                __str_escape_s=${__str_escape_s#"$__str_escape_p"}
                __str_escape_out=$__str_escape_out$__str_escape_p\\${__str_escape_s%"${__str_escape_s#?}"}
                __str_escape_s=${__str_escape_s#?}
                ;;
            *) break ;;
        esac
    done
    shell.retvar "$2" "$__str_escape_out$__str_escape_s"
}
