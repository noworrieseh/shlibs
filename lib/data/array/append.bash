# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.append NAME VALUE...   add VALUE... to the end of NAME, in the order given.
__data_array_append() {
    [ $# -ge 1 ] || return 2
    data.array.isarray "$1" || return 2
    local __data_array_append_n=$1
    shift
    [ $# -gt 0 ] || return 0
    eval "$__data_array_append_n+=(\"\$@\")"
}
