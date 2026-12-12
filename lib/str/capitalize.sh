# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.upper str._utf8 shell.retvar

# str.capitalize STRING [OUTVAR]   see capitalize.  The sh file: the first character is a whole UTF-8
# character (lib/str/_utf8), not its first byte.
__str_capitalize() {
    local __str_capitalize_c __str_capitalize_f __str_capitalize_r
    __str_u8_first "$1" __str_capitalize_c __str_capitalize_r
    str.upper "$__str_capitalize_c" __str_capitalize_f
    shell.retvar "$2" "$__str_capitalize_f$__str_capitalize_r"
}
