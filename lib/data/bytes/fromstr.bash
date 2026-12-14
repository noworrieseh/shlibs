# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See fromstr.  bash: the characters become byte values with __data_bytes_codes (data.bytes._common:
# one printf -v '%d' per character, in the C locale, in pieces of 256), into a local array assigned
# once.
shlibs.import data.bytes._common

__data_bytes_fromstr() {
    data.array.isarray "$2" || return 2
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    local __dbfs_lc=${LC_ALL-}   # for bash 3.2.0: assigned back before returning
    local LC_ALL=C
    local -a __dbfs_o=()
    __data_bytes_codes "$1" __dbfs_o
    if (( ${#__dbfs_o[@]} )); then eval "$2=(\"\${__dbfs_o[@]}\")"; else eval "$2=()"; fi
    LC_ALL=$__dbfs_lc
}
