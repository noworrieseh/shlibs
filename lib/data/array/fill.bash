# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.fill: same as the default, but on a native array.  Status 0; 2 for a bad NAME.
__data_array_fill() {
    [ $# -ge 1 ] || return 2
    data.array.isarray "$1" || return 2
    local __arf_name=$1
    shift
    eval "$__arf_name=()"
    if [ $# -gt 0 ]; then
        eval "$__arf_name=(\"\$@\")"
    fi
}
