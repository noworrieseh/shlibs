# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See sort.  zsh sorts natively; emulate -L makes the arrays behave the same whatever
# options the caller (for example shlibs.compat) has set, and restores them on return.
__data_array_sort() {
    [ $# -eq 1 ] || return 2
    emulate -L zsh
    data.array.isarray "$1" || return 2
    local LC_ALL=C
    eval "$1=(\"\${(@o)$1}\")"
}
