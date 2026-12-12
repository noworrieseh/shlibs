# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isint str._utf8 shell.retvar

# str.truncate STRING WIDTH SUFFIX [OUTVAR]   see truncate.  The sh file: WIDTH, STRING and SUFFIX are
# measured in characters of UTF-8 text (lib/str/_utf8), not in the bytes dash counts.
__str_truncate() {
    local __str_truncate_k __str_truncate_n __str_truncate_h __str_truncate_r __str_truncate_w
    [ $# -ge 3 ] || return 2
    str.isint "$2" __str_truncate_w || return 2
    [ "$__str_truncate_w" -ge 0 ] || return 2
    __str_u8_len "$1" __str_truncate_n
    if [ "$__str_truncate_n" -le "$__str_truncate_w" ]; then
        shell.retvar "$4" "$1"
        return
    fi
    __str_u8_len "$3" __str_truncate_k
    __str_truncate_k=$((__str_truncate_w - __str_truncate_k))
    [ "$__str_truncate_k" -ge 0 ] || return 2
    __str_u8_take "$1" "$__str_truncate_k" __str_truncate_h __str_truncate_r
    shell.retvar "$4" "$__str_truncate_h$3"
}
