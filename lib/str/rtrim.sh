# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8 shell.retvar

# str.rtrim STRING [OUTVAR]   see rtrim.  The sh file: Unicode white space too (see trim.sh).
__str_rtrim() {
    local __str_rtrim_s
    __str_u8_rws "$1" __str_rtrim_s
    shell.retvar "$2" "$__str_rtrim_s"
}
