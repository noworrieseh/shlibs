# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8 shell.retvar

# str.trim STRING [OUTVAR]   see trim.  The sh file: white space includes the Unicode spaces bash and
# zsh count in a UTF-8 locale (no-break space, U+2000-U+200A, U+3000, ...; lib/str/_utf8), which
# dash's byte-wise [[:space:]] does not see.
__str_trim() {
    local __str_trim_s
    __str_u8_lws "$1" __str_trim_s
    __str_u8_rws "$__str_trim_s" __str_trim_s
    shell.retvar "$2" "$__str_trim_s"
}
