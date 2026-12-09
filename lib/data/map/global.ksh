# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See global.  ksh93: `typeset -A NAME` in a POSIX function makes a global.  A name is taken when
# `typeset +p` shows anything for it, which covers a variable declared without a value.
__data_map_global() {
    shlibs.isvarname "$1" || return 2
    [[ -z $(typeset +p "$1") ]] || return 1
    typeset -A "$1"
}
