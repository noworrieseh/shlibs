# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See valid.  zsh: one expansion tests every element at once: ${A:#PATTERN} drops the elements that
# match PATTERN, the numbers 0 to 255 written without leading zeros, so A is a byte array when
# nothing is left.  No loop and no join: a 16 KB array takes about 2 ms.  A name that is not an
# array is status 2, as in the default.
shlibs.import data.array.isarray

__data_bytes_valid() {
    data.array.isarray "$1" || return 2
    setopt localoptions noksharrays
    local -a __dbv_b
    __dbv_b=("${(@)${(@P)1}:#(0|[1-9]|[1-9][0-9]|1[0-9][0-9]|2[0-4][0-9]|25[0-5])}")
    (( ${#__dbv_b} == 0 )) || return 1
    if [[ -n ${2-} ]]; then
        shlibs.isvarname "$2" || return 2
        : ${(P)2::=${(j: :)${(@P)1}}}
    fi
}
