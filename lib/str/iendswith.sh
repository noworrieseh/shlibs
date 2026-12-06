# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.ieq str._utf8

# str.iendswith STRING SUFFIX   see iendswith.  The sh file: the tail of STRING is as many characters
# of UTF-8 text as SUFFIX has (lib/str/_utf8), not as many bytes.
__str_iendswith() {
    local __str_iew_head __str_iew_tail __str_iew_n __str_iew_m
    [ $# -eq 2 ] || return 2
    __str_u8_len "$1" __str_iew_n
    __str_u8_len "$2" __str_iew_m
    [ "$__str_iew_n" -ge "$__str_iew_m" ] || return 1
    __str_u8_take "$1" "$((__str_iew_n - __str_iew_m))" __str_iew_head __str_iew_tail
    str.ieq "$__str_iew_tail" "$2"
}
