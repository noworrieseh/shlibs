# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See write.  zsh: as write.bash, one printf for the \xHH escapes (__data_bytes_valid_fmt in
# _common.zsh) and one printf '%b' to write them.
shlibs.import data.bytes._common

__data_bytes_write() {
    __data_bytes_valid_fmt "$1" '\\x%02x' 4 || return 2
    if [[ -n ${2-} ]]; then
        { printf '%b' "$__data_bytes_valid_out" >"$2"; } 2>/dev/null || return 1
    else
        printf '%b' "$__data_bytes_valid_out"
    fi
}
