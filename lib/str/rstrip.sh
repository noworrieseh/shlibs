# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8 shell.retvar

# str.rstrip STRING PATTERN [OUTVAR]   see rstrip.  The sh file.
# dash matches `?` and [...] against bytes, so when PATTERN has either and the text is not ASCII,
# the match runs on a copy with one byte per character (lib/str/_utf8, "Patterns"): the characters
# PATTERN names keep bytes of their own and all others share one.  Only lengths are taken from the
# copy; the result is cut from the original text.  A [...] range or class (`[à-ü]`, `[[:alpha:]]`)
# still matches bytes, not characters; so does a PATTERN with more than 127 different non-ASCII
# characters.
__str_rstrip() {
    local __srs_p __srs_t __srs_h __srs_r
    if __str_u8_globneed "$2" "$1" && __str_u8_pmap "$2" __srs_p; then
        __str_u8_tmap "$1" __srs_t
        __srs_r=${__srs_t%%$__srs_p}
        __str_u8_take "$1" "${#__srs_r}" __srs_h __srs_r
        shell.retvar "$3" "$__srs_h"
        return
    fi
    shell.retvar "$3" "${1%%$2}"
}
