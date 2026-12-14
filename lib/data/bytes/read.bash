# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See read.  bash (3.2 to 5.x): read -r -d '' in the C locale, without a process: each NUL ends a
# piece and stands for a 0.  The bytes are appended to a local array, which is assigned once (a
# string built up and split at the end grew slower with the square of the size: 16 KB took 2.5 s).
# The characters of each piece become byte values with __data_bytes_codes (data.bytes._common).
shlibs.import data.bytes._common

__data_bytes_read() {
    data.array.isarray "$2" || return 2
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    [[ -r $1 && ! -d $1 ]] || return 1
    local __dbr_lc=${LC_ALL-} LC_ALL=C __dbr_c __dbr_last=0
    local -a __dbr_o=()
    while :; do
        IFS= read -r -d '' __dbr_c || __dbr_last=1
        __data_bytes_codes "$__dbr_c" __dbr_o
        (( __dbr_last )) && break
        __dbr_o+=(0)
    done <"$1"
    eval "$2=(\"\${__dbr_o[@]}\")"
    LC_ALL=$__dbr_lc
}
