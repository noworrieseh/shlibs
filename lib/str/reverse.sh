# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8 shell.retvar

# str.reverse STRING [OUTVAR]   see reverse.  The sh file: UTF-8 characters are kept whole
# (lib/str/_utf8); ASCII text is reversed a byte at a time as in the default.
__str_reverse() {
    local __str_reverse_out= __str_reverse_r __str_reverse_s=$1 __str_reverse_c
    case $1 in
        *$__str_u8_H*)
            while __str_u8_first "$__str_reverse_s" __str_reverse_c __str_reverse_s; do
                __str_reverse_out=$__str_reverse_c$__str_reverse_out
            done
            ;;
        *)
            while [ -n "$__str_reverse_s" ]; do
                __str_reverse_r=${__str_reverse_s#?}
                __str_reverse_out=${__str_reverse_s%"$__str_reverse_r"}$__str_reverse_out
                __str_reverse_s=$__str_reverse_r
            done
            ;;
    esac
    shell.retvar "$2" "$__str_reverse_out"
}
