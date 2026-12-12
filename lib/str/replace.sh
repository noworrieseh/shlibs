# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8 shell.retvar

# str.replace VAR PATTERN REPLACEMENT   see replace.  The sh file.
# dash matches `?` and [...] against bytes, so when PATTERN has either and the text is not ASCII,
# the match runs on a copy with one byte per character (lib/str/_utf8, "Patterns"): the characters
# PATTERN names keep bytes of their own and all others share one.  Only lengths are taken from the
# copy; the result is cut from the original text.  A [...] range or class (`[à-ü]`, `[[:alpha:]]`)
# still matches bytes, not characters; so does a PATTERN with more than 127 different non-ASCII
# characters.
# REPLACEMENT is literal and goes in as it is.
__str_replace() {
    local __srp_s __srp_p __srp_t __srp_pre __srp_rest __srp_h __srp_r __srp_m
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" || return 2
    [ -n "$2" ] || return 1
    eval "__srp_s=\${$1}"
    if __str_u8_globneed "$2" "$__srp_s" && __str_u8_pmap "$2" __srp_p; then
        __str_u8_tmap "$__srp_s" __srp_t
    else
        __srp_p=$2 __srp_t=$__srp_s
    fi
    case $__srp_t in
        *$__srp_p*) ;;
        *) return 1 ;;
    esac
    __srp_pre=${__srp_t%%$__srp_p*}
    __srp_rest=${__srp_t#"$__srp_pre"}
    __srp_r=${__srp_rest##$__srp_p}
    if [ "$__srp_t" = "$__srp_s" ]; then           # not mapped: cut the bytes directly
        shell.retvar "$1" "$__srp_pre$3$__srp_r"
        return
    fi
    __str_u8_take "$__srp_s" "${#__srp_pre}" __srp_h __srp_s
    __str_u8_take "$__srp_s" "$((${#__srp_rest} - ${#__srp_r}))" __srp_m __srp_s
    shell.retvar "$1" "$__srp_h$3$__srp_s"
}
