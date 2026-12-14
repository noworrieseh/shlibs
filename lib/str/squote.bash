# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# str.squote STRING [OUTVAR] (see squote).  bash (3.2 on; squote.zsh sources this file): one
# ${1//\'/...} instead of the default's loop, which scans the rest of the string again at every quote
# (a 34 KB file took 270 ms that way).  The replacement is a variable, so that no bash version reads
# its backslash or a `&` in it (bash 5.2's patsub_replacement) as anything but itself.
#
# bash 3.2 does it in the C locale (local LC_ALL=C, put back on return): in a UTF-8 locale it matches
# the pattern as wide characters, and an 80 KB file took over 12 s (1 s in C; shlibs export quotes
# every library file).  The bytes are the same: ' is ASCII, and no UTF-8 sequence holds its byte.
if shlibs.bashbefore 4 0; then
    __str_squote() {
        local __str_squote_lc=${LC_ALL-} LC_ALL=C __str_squote_r="'\\''" __str_squote_s
        __str_squote_s=${1//\'/$__str_squote_r}
        LC_ALL=$__str_squote_lc   # for bash 3.2.0: reloads the caller's locale
        shell.retvar "$2" "'$__str_squote_s'"
    }
else
    __str_squote() {
        local __str_squote_r="'\\''" __str_squote_s
        __str_squote_s=${1//\'/$__str_squote_r}
        shell.retvar "$2" "'$__str_squote_s'"
    }
fi
