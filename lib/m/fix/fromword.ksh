# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import m.fix._fix shell.retvar

# See fromword.  ksh93 (_fix.ksh, toword.ksh): WORD is read as text, never by arithmetic.
__m_fix_fromword() {
    [ $# -ge 2 ] && [ $# -le 3 ] || return 2
    local __mfr2_b __mfr2_s __mfr2_w=$2
    case $__mfr2_w in '(-9223372036854775807-1)'|'(-9223372036854775807 - 1)') __mfr2_w=-9223372036854775808 ;; esac
    if __m_fix_type "$1" __mfr2_b __mfr2_s && __m_fix_in 64 1 "$__mfr2_w" __mfr2_w; then
        if [ "$__mfr2_b" -lt 64 ]; then
            __m_fix_in "$__mfr2_b" "$__mfr2_s" "$__mfr2_w" __mfr2_w || __mfr2_w=
        else
            __m_fix_reword 1 "$__mfr2_s" "$__mfr2_w" __mfr2_w
        fi
        if [ -n "$__mfr2_w" ]; then
            shell.retvar "$3" "$__mfr2_w"
            return
        fi
    fi
    [ -z "$3" ] || shlibs.isvarname "$3" || return 2
    __m_dec_clear "$3"
    return 2
}
