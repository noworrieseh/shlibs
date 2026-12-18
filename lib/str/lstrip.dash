# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8 shell.retvar

# str.lstrip STRING PATTERN [OUTVAR]   see lstrip.  The sh file.
# dash matches `?` and [...] against bytes, so when PATTERN has either and the text is not ASCII,
# the match runs on a copy with one byte per character (lib/str/_utf8, "Patterns"): the characters
# PATTERN names keep bytes of their own and all others share one.  Only lengths are taken from the
# copy; the result is cut from the original text.  A [...] range or class (`[à-ü]`, `[[:alpha:]]`)
# still matches bytes, not characters; so does a PATTERN with more than 127 different non-ASCII
# characters.
__str_lstrip() {
    local __sls_p __sls_t __sls_h __sls_r
    if __str_u8_globneed "$2" "$1" && __str_u8_pmap "$2" __sls_p; then
        __str_u8_tmap "$1" __sls_t
        __sls_r=${__sls_t##$__sls_p}
        __str_u8_take "$1" "$((${#__sls_t} - ${#__sls_r}))" __sls_h __sls_r
        shell.retvar "$3" "$__sls_r"
        return
    fi
    shell.retvar "$3" "${1##$2}"
}
