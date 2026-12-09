# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See concat.  ksh93: NAME+=("${SRC[@]}") for each SRC (NAME may be one of them: its elements are
# expanded before they are added).  Every array is checked first.  An empty SRC is skipped: in a function,
# NAME+=() with nothing in the parentheses left NAME no longer an array (ksh93u+).
__data_array_concat() {
    (( $# >= 2 )) || return 2
    for __dact_s in "$@"; do data.array.isarray "$__dact_s" || return 2; done
    __dact_d=$1
    shift
    for __dact_s in "$@"; do
        eval "(( \${#$__dact_s[@]} == 0 )) || $__dact_d+=(\"\${$__dact_s[@]}\")"
    done
    return 0
}
