# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# See tohex.  ksh93 (_fix.ksh): a 64-bit pattern is printed from its two halves (__m_fix_halves), which
# arithmetic cannot take from a 64-bit value; narrower types are the default's.
__m_fix_base __m_fix_tohex

__m_fix_tohex() {
    case $1 in i64|u64) ;; *) __m_fix_tohex_base "$@"; return ;; esac
    [ $# -ge 2 ] && [ $# -le 3 ] || return 2
    [ -z "$3" ] || shlibs.isvarname "$3" || return 2
    __m_dec_clear "$3"
    local __mfh_s=0 __mfh_w __mfh_h __mfh_l __mfh_r
    [ "$1" = u64 ] || __mfh_s=1
    __m_fix_in 64 "$__mfh_s" "$2" __mfh_w || return 2
    __m_fix_halves "$__mfh_s" "$__mfh_w" __mfh_h __mfh_l
    shlibs.printf __mfh_r '%08x%08x' "$__mfh_h" "$__mfh_l"
    shell.retvar "$3" "$__mfh_r"
}
