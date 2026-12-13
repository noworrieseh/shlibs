# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base
shlibs.import m.fix._fix m.fix.tohex m.fix.toword

# See _word.  ksh93's arithmetic is exact only below 2^53 (lib/m/DESIGN.md "ksh93: 53-bit arithmetic"):
# a word of more than 15 digits is cut into bytes from its 16 hex digits (m.fix.tohex i64), and 8 bytes
# are joined as hex and read with m.fix.toword i64.  Shorter words and fewer bytes are the default's.
__m_fix_base __data_bytes_wtob
__m_fix_base __data_bytes_btow

__data_bytes_wtob() {
    [ ${#1} -gt 15 ] || { __data_bytes_wtob_base "$@"; return; }
    local __dbwt_h __dbwt_r= __dbwt_k
    m.fix.tohex i64 "$1" __dbwt_h
    __dbwt_h=${__dbwt_h:$((16 - (2 * $2)))}
    if [ "$3" = 1 ]; then
        for (( __dbwt_k = 0; __dbwt_k < $2; __dbwt_k++ )); do __dbwt_r="$__dbwt_r $((16#${__dbwt_h:2*__dbwt_k:2}))"; done
    else
        for (( __dbwt_k = $2 - 1; __dbwt_k >= 0; __dbwt_k-- )); do __dbwt_r="$__dbwt_r $((16#${__dbwt_h:2*__dbwt_k:2}))"; done
    fi
    eval "$4=\$__dbwt_r"
}

__data_bytes_btow() {
    [ "$1" -gt 6 ] || { __data_bytes_btow_base "$@"; return; }
    local __dbbw_n=$1 __dbbw_b=$2 __dbbw_o=$3 __dbbw_h= __dbbw_t
    shift 3
    while [ "$__dbbw_n" -gt 0 ]; do
        shlibs.printf __dbbw_t '%02x' "$1"
        if [ "$__dbbw_b" = 1 ]; then __dbbw_h=$__dbbw_h$__dbbw_t; else __dbbw_h=$__dbbw_t$__dbbw_h; fi
        shift
        __dbbw_n=$((__dbbw_n - 1))
    done
    m.fix.toword i64 "0x$__dbbw_h" "$__dbbw_o"
}
