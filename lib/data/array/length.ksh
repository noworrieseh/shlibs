# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray shell.retvar

# See length.  ksh93: ${#NAME[@]}.
__data_array_length() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    data.array.isarray "$1" || return 2
    eval "__dale_n=\${#$1[@]}"
    shell.retvar "$2" "$__dale_n"
}
