# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import m.fix._fix shell.retvar

# See toword.  ksh93 (_fix.ksh): the same text as the other shells, the type's value or for u64 the
# signed number with its bits, except that -2^63 is the plain -9223372036854775808.  ksh93's arithmetic
# rounds above 2^53, so a 64-bit word is for m.fix (fromword, the _fast variants) and the libraries
# that take it apart as text, not for $(( )).
__m_fix_toword() {
    [ $# -ge 2 ] && [ $# -le 3 ] || return 2
    local __mfw_b __mfw_s __mfw_w
    if __m_fix_type "$1" __mfw_b __mfw_s && __m_fix_in "$__mfw_b" "$__mfw_s" "$2" __mfw_w; then
        [ "$1" != u64 ] || __m_fix_reword 0 1 "$__mfw_w" __mfw_w
        shell.retvar "$3" "$__mfw_w"
        return
    fi
    [ -z "$3" ] || shlibs.isvarname "$3" || return 2
    __m_dec_clear "$3"
    return 2
}
