# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isint str._utf8 shell.retvar

# str.wrap STRING WIDTH [OUTVAR]   see wrap.  The sh file: widths are counted in characters of UTF-8
# text (lib/str/_utf8), and the Unicode spaces bash and zsh treat as white space separate words too:
# they become ASCII spaces first (words are joined with one space in any case).
__str_wrap_nl='
'
__str_wrap() {
    local __str_wrap_line __str_wrap_out __str_wrap_s __str_wrap_w __str_wrap_word
    local __str_wrap_c __str_wrap_ln __str_wrap_wn
    [ $# -ge 2 ] || return 2
    str.isint "$2" __str_wrap_w || return 2
    [ "$__str_wrap_w" -ge 1 ] || return 2
    __str_wrap_s=$1
    case $__str_wrap_s in
        *$__str_u8_H*)
            __str_wrap_out=
            while :; do
                case $__str_wrap_s in *$__str_u8_H*) ;; *) break ;; esac
                __str_wrap_word=${__str_wrap_s%%$__str_u8_H*}
                __str_u8_first "${__str_wrap_s#"$__str_wrap_word"}" __str_wrap_c __str_wrap_s
                __str_u8_isws "$__str_wrap_c" && __str_wrap_c=' '
                __str_wrap_out=$__str_wrap_out$__str_wrap_word$__str_wrap_c
            done
            __str_wrap_s=$__str_wrap_out$__str_wrap_s
            ;;
    esac
    __str_wrap_out=
    __str_wrap_line=
    __str_wrap_ln=0
    while :; do
        __str_wrap_s=${__str_wrap_s#"${__str_wrap_s%%[![:space:]]*}"}
        [ -n "$__str_wrap_s" ] || break
        __str_wrap_word=${__str_wrap_s%%[[:space:]]*}
        __str_wrap_s=${__str_wrap_s#"$__str_wrap_word"}
        __str_u8_len "$__str_wrap_word" __str_wrap_wn
        if [ -z "$__str_wrap_line" ]; then
            __str_wrap_line=$__str_wrap_word __str_wrap_ln=$__str_wrap_wn
        elif [ $((__str_wrap_ln + 1 + __str_wrap_wn)) -le "$__str_wrap_w" ]; then
            __str_wrap_line="$__str_wrap_line $__str_wrap_word" __str_wrap_ln=$((__str_wrap_ln + 1 + __str_wrap_wn))
        else
            __str_wrap_out=$__str_wrap_out$__str_wrap_line$__str_wrap_nl
            __str_wrap_line=$__str_wrap_word __str_wrap_ln=$__str_wrap_wn
        fi
    done
    shell.retvar "$3" "$__str_wrap_out$__str_wrap_line"
}
