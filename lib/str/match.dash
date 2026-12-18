# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8

# str.match STRING PATTERN   see match.  The sh file.
# dash matches `?` and [...] against bytes, so when PATTERN has either and the text is not ASCII,
# the match runs on a copy with one byte per character (lib/str/_utf8, "Patterns"): the characters
# PATTERN names keep bytes of their own and all others share one.  Only lengths are taken from the
# copy; the result is cut from the original text.  A [...] range or class (`[à-ü]`, `[[:alpha:]]`)
# still matches bytes, not characters; so does a PATTERN with more than 127 different non-ASCII
# characters.
__str_match() {
    [ $# -eq 2 ] || return 2
    local __smt_p __smt_t
    if __str_u8_globneed "$2" "$1" && __str_u8_pmap "$2" __smt_p; then
        __str_u8_tmap "$1" __smt_t
        case $__smt_t in
            $__smt_p) return 0 ;;
        esac
        return 1
    fi
    case $1 in
        $2) return 0 ;;
    esac
    return 1
}
