# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See reverse.  (Oa) lists the elements in reverse order.
__data_array_reverse() {
    [ $# -eq 1 ] || return 2
    emulate -L zsh
    data.array.isarray "$1" || return 2
    eval "$1=(\"\${(@Oa)$1}\")"
}
