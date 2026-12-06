# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See eq_fast.  zsh: copies of the two arrays (zsh has no namerefs), then one arithmetic command
# per byte, every byte looked at.

__data_bytes_eq_fast() {
    setopt localoptions noksharrays
    local -a __dbef_a __dbef_b
    __dbef_a=("${(@P)1}") __dbef_b=("${(@P)2}")
    local -i __dbef_i __dbef_d=0 __dbef_n=${#__dbef_a}
    (( __dbef_n == ${#__dbef_b} )) || return 1
    for (( __dbef_i = 1; __dbef_i <= __dbef_n; __dbef_i++ )); do
        (( __dbef_d |= __dbef_a[__dbef_i] ^ __dbef_b[__dbef_i] ))
    done
    (( __dbef_d == 0 ))
}
