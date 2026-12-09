# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See undeclare.  ksh93: native arrays, as undeclare.bash.
__data_array_undeclare() {
    [ $# -ge 1 ] || return 2
    for __dau_n in "$@"; do
        data.array.isarray "$__dau_n" || return 2
    done
    unset "$@"
    return 0
}
