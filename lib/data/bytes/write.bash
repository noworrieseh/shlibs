# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See write.  bash (3.2 to 5.x): one printf turns the whole array into \xHH escapes (checked as it
# is made: __data_bytes_valid_fmt in _common.bash), and one printf '%b' writes them out, NULs
# included (printing, unlike storing in a variable, can produce NUL).
shlibs.import data.bytes._common

__data_bytes_write() {
    __data_bytes_valid_fmt "$1" '\\x%02x' 4 || return 2
    if [[ -n ${2-} ]]; then
        printf '%b' "$__data_bytes_valid_out" 2>/dev/null >"$2" || return 1
    else
        printf '%b' "$__data_bytes_valid_out"
    fi
}
