# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See eq_fast.  bash 4.3+: namerefs to the two arrays, no copy; bash 3.2: copies made with one
# eval.  Then one arithmetic command per byte, every byte looked at.

if shlibs.bashbefore 4 3; then
    __data_bytes_eq_fast() {
        local -a __dbef_a __dbef_b
        eval "__dbef_a=(\"\${$1[@]}\") __dbef_b=(\"\${$2[@]}\")"
        local -i __dbef_i __dbef_d=0 __dbef_n=${#__dbef_a[@]}
        (( __dbef_n == ${#__dbef_b[@]} )) || return 1
        for (( __dbef_i = 0; __dbef_i < __dbef_n; __dbef_i++ )); do
            (( __dbef_d |= __dbef_a[__dbef_i] ^ __dbef_b[__dbef_i] ))
        done
        (( __dbef_d == 0 ))
    }
else
    __data_bytes_eq_fast() {
        local -n __dbef_a=$1 __dbef_b=$2
        local -i __dbef_i __dbef_d=0 __dbef_n=${#__dbef_a[@]}
        (( __dbef_n == ${#__dbef_b[@]} )) || return 1
        for (( __dbef_i = 0; __dbef_i < __dbef_n; __dbef_i++ )); do
            (( __dbef_d |= __dbef_a[__dbef_i] ^ __dbef_b[__dbef_i] ))
        done
        (( __dbef_d == 0 ))
    }
fi
