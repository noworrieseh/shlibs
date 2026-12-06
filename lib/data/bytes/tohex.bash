# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See tohex.  bash (3.2 to 5.x): one printf '%02x' over the whole array, checked as it is made
# (__data_bytes_valid_fmt in _common.bash).
shlibs.import data.bytes._common

__data_bytes_tohex() {
    __data_bytes_valid_fmt "$1" '%02x' 2 || return 2
    if [[ -n ${2-} ]]; then
        shlibs.isvarname "$2" || return 2
        printf -v "$2" '%s' "$__data_bytes_valid_out"
    else
        printf '%s\n' "$__data_bytes_valid_out"
    fi
}
