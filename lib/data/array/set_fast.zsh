# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.array.set_fast NAME INDEX VALUE (see set_fast).  zsh: the subscript is INDEX + 1, or INDEX
# under ksh_arrays (shlibs.compat).
__data_array_set_fast() {
    if [[ -o ksharrays ]]; then
        eval "$1[\$2]=\$3"
    else
        eval "$1[$(( $2 + 1 ))]=\$3"      # computed first: zsh reads a space in an assignment's subscript as a pattern
    fi
}
