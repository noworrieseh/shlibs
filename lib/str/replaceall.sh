# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8 shell.retvar

# str.replaceall VAR PATTERN REPLACEMENT   see replaceall.  The sh file.
# dash matches `?` and [...] against bytes, so when PATTERN has either and the text is not ASCII,
# the match runs on a copy with one byte per character (lib/str/_utf8, "Patterns"): the characters
# PATTERN names keep bytes of their own and all others share one.  Only lengths are taken from the
# copy; the result is cut from the original text.  A [...] range or class (`[à-ü]`, `[[:alpha:]]`)
# still matches bytes, not characters; so does a PATTERN with more than 127 different non-ASCII
# characters.
# The loop is the default's, run on the copy, with the original text cut alongside it (the same
# number of characters each step).  REPLACEMENT is literal and goes in as it is.
__str_replaceall() {
    local __sra_s __sra_p __sra_t __sra_pre __sra_rest __sra_out __sra_n __sra_c __sra_u8
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" || return 2
    [ -n "$2" ] || return 1
    eval "__sra_s=\${$1}"
    __sra_u8=0
    if __str_u8_globneed "$2" "$__sra_s" && __str_u8_pmap "$2" __sra_p; then
        __str_u8_tmap "$__sra_s" __sra_t
        __sra_u8=1
    else
        __sra_p=$2 __sra_t=$__sra_s
    fi
    __sra_out=
    __sra_n=0
    while :; do
        case $__sra_t in
            *$__sra_p*) ;;
            *) break ;;
        esac
        __sra_pre=${__sra_t%%$__sra_p*}
        __sra_t=${__sra_t#"$__sra_pre"}
        __sra_rest=${__sra_t##$__sra_p}
        if [ "$__sra_u8" -eq 1 ]; then
            __str_u8_take "$__sra_s" "${#__sra_pre}" __sra_c __sra_s
        else
            __sra_c=$__sra_pre __sra_s=$__sra_t      # not mapped: the copy is the text
        fi
        __sra_out=$__sra_out$__sra_c$3
        __sra_n=$((__sra_n + 1))
        if [ "$__sra_rest" = "$__sra_t" ]; then
            [ -n "$__sra_t" ] || break
            __sra_t=${__sra_t#?}                     # an empty match: keep one character, move on
            if [ "$__sra_u8" -eq 1 ]; then
                __str_u8_take "$__sra_s" 1 __sra_c __sra_s
            else
                __sra_c=${__sra_s%"$__sra_t"} __sra_s=$__sra_t
            fi
            __sra_out=$__sra_out$__sra_c
        else
            if [ "$__sra_u8" -eq 1 ]; then
                __str_u8_take "$__sra_s" "$((${#__sra_t} - ${#__sra_rest}))" __sra_c __sra_s
            else
                __sra_s=$__sra_rest
            fi
            __sra_t=$__sra_rest
        fi
        [ -n "$__sra_t" ] || break
    done
    [ "$__sra_n" -gt 0 ] || return 1
    shell.retvar "$1" "$__sra_out$__sra_s"
}
