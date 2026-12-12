# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isint str.repeat str._utf8 shell.retvar

# str.center STRING WIDTH CHAR [OUTVAR]   see center.  The sh file: WIDTH and CHAR (one character, which
# may be a UTF-8 one) are counted in characters (lib/str/_utf8), not in the bytes dash counts.
__str_center() {
    local __str_pad_c __str_pad_f __str_pad_l __str_pad_n __str_pad_w __str_pad_k
    [ $# -ge 3 ] || return 2
    str.isint "$2" __str_pad_w || return 2
    case $3 in
        '') __str_pad_c=' ' ;;
        *) __str_u8_len "$3" __str_pad_k; [ "$__str_pad_k" -eq 1 ] || return 2; __str_pad_c=$3 ;;
    esac
    __str_u8_len "$1" __str_pad_k
    __str_pad_n=$((__str_pad_w - __str_pad_k))
    if [ "$__str_pad_n" -le 0 ]; then
        shell.retvar "$4" "$1"
        return
    fi
    str.repeat "$__str_pad_c" "$((__str_pad_n / 2))" __str_pad_l
    str.repeat "$__str_pad_c" "$((__str_pad_n - __str_pad_n / 2))" __str_pad_f
    shell.retvar "$4" "$__str_pad_l$1$__str_pad_f"
}
