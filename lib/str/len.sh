# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8 shlibs.retvar

# str.len STRING [OUTVAR]   see len.  The sh file: dash counts bytes in ${#s}, so the characters of
# UTF-8 text are counted by __str_u8_len (lib/str/_utf8): its bytes less its continuation bytes.
__str_len() {
    local __sl_n
    __str_u8_len "$1" __sl_n
    shlibs.retvar "$2" "$__sl_n"
}
