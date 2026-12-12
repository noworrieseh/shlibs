# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See native.  ksh93: set -A OUT -- "${ARRAY[@]}", because OUT=() is an empty compound variable there, not
# an array (DESIGN.md, "ksh93"); set -A with no values leaves an empty array.
__data_array_native() {
    [ $# -eq 2 ] || return 2
    data.array.isarray "$1" || return 2
    shlibs.isvarname "$2" || return 2
    eval "set -A $2 -- \"\${$1[@]}\""
}
