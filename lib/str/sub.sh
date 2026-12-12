# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isint str._utf8 shell.retvar

# str.sub STRING START LEN [OUTVAR]   see sub.  The sh file: positions in characters of UTF-8 text
# (lib/str/_utf8), not in the bytes dash counts.
__str_sub() {
    [ $# -ge 3 ] || return 2
    local __ssb_st __ssb_n __ssb_ln __ssb_h __ssb_r
    str.isint "$2" __ssb_st || return 2
    __str_u8_len "$1" __ssb_n
    [ "$__ssb_st" -ge 0 ] || __ssb_st=$((__ssb_n + __ssb_st))
    [ "$__ssb_st" -ge 0 ] || __ssb_st=0
    [ "$__ssb_st" -le "$__ssb_n" ] || __ssb_st=$__ssb_n
    if [ -z "$3" ]; then
        __ssb_ln=$((__ssb_n - __ssb_st))
    else
        str.isint "$3" __ssb_ln || return 2
        if [ "$__ssb_ln" -lt 0 ]; then
            __ssb_ln=$((__ssb_n + __ssb_ln - __ssb_st))
            [ "$__ssb_ln" -ge 0 ] || __ssb_ln=0
        elif [ $((__ssb_st + __ssb_ln)) -gt "$__ssb_n" ]; then
            __ssb_ln=$((__ssb_n - __ssb_st))
        fi
    fi
    __str_u8_take "$1" "$__ssb_st" __ssb_h __ssb_r
    __str_u8_take "$__ssb_r" "$__ssb_ln" __ssb_h __ssb_r
    shell.retvar "$4" "$__ssb_h"
}
