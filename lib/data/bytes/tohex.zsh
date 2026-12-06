# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See tohex.  zsh: as tohex.bash, one printf over the whole array (__data_bytes_valid_fmt in
# _common.zsh).
shlibs.import data.bytes._common

__data_bytes_tohex() {
    __data_bytes_valid_fmt "$1" '%02x' 2 || return 2
    if [[ -n ${2-} ]]; then
        shlibs.isvarname "$2" || return 2
        : ${(P)2::=$__data_bytes_valid_out}
    else
        print -r -- "$__data_bytes_valid_out"
    fi
}
