# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.ieq str._utf8

# str.istartswith STRING PREFIX   see istartswith.  The sh file: the head of STRING is as many
# characters of UTF-8 text as PREFIX has (lib/str/_utf8), not as many bytes.
__str_istartswith() {
    local __str_isw_head __str_isw_n __str_isw_m __str_isw_r
    [ $# -eq 2 ] || return 2
    __str_u8_len "$1" __str_isw_n
    __str_u8_len "$2" __str_isw_m
    [ "$__str_isw_n" -ge "$__str_isw_m" ] || return 1
    __str_u8_take "$1" "$__str_isw_m" __str_isw_head __str_isw_r
    str.ieq "$__str_isw_head" "$2"
}
