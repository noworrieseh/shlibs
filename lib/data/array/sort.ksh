# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See sort.  ksh93: `set -s` sorts the positional parameters in the shell itself, by bytes in the C locale
# (a local LC_ALL=C), which is the order every shell's data.array.sort gives; then one assignment.
__data_array_sort() {
    [ $# -eq 1 ] || return 2
    data.array.isarray "$1" || return 2
    local LC_ALL=C __dasort_n=$1
    eval "set -- \"\${$1[@]}\""
    (( $# > 1 )) || return 0
    set -s -- "$@"
    eval "$__dasort_n=(\"\$@\")"
}
