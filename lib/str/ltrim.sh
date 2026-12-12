# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8 shell.retvar

# str.ltrim STRING [OUTVAR]   see ltrim.  The sh file: Unicode white space too (see trim.sh).
__str_ltrim() {
    local __str_ltrim_s
    __str_u8_lws "$1" __str_ltrim_s
    shell.retvar "$2" "$__str_ltrim_s"
}
