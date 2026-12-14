# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# See readwords.  bash (3.2 to 5.x): up to 256 bytes with read -r -d '' -n in the C locale, no process.
# read stops at a NUL, which it takes: the NUL is counted as a 0 and the read goes on.  The characters
# become byte values with __data_bytes_codes (data.bytes._common) into a local array, joined once.
# Above 256 bytes the portable dd loop (__io_fd_readwords_dd, sourced from the default) is faster: on
# macOS the old per-character loop took 2.9 ms for 256 bytes and 7.1 ms for 512, against 3.6 and 4.0 ms
# for dd | od (2.6 s against 10 ms at 16 KB; bash 3.2 crosses a little lower), IO.md section 4.4.
shlibs.import data.bytes._common str.isdigit
shlibs.base

__io_fd_readwords() {
    [[ $# -eq 3 || $# -eq 4 ]] || return 2
    str.isdigit "$1" "$2" || return 2
    shlibs.isvarname "$3" || return 2
    [[ $# -eq 3 ]] || shlibs.isvarname "$4" || return 2
    (( 10#$2 <= 256 )) || { __io_fd_readwords_dd "$@"; return; }
    local __io_fr_lc=${LC_ALL-} LC_ALL=C IFS=' ' __io_fr_n=$((10#$2)) __io_fr_c __io_fr_rc __io_fr_got
    local -a __io_fr_o=()
    while (( __io_fr_n > 0 )); do
        IFS= read -r -d '' -n "$__io_fr_n" -u "$1" __io_fr_c
        __io_fr_rc=$?
        if (( ${#__io_fr_c} > 0 )); then
            __data_bytes_codes "$__io_fr_c" __io_fr_o
            __io_fr_n=$(( __io_fr_n - ${#__io_fr_c} ))
        fi
        (( __io_fr_n > 0 )) || break
        (( __io_fr_rc == 0 )) || break            # the end
        __io_fr_o+=(0)                            # read stopped at a NUL
        __io_fr_n=$(( __io_fr_n - 1 ))
    done
    LC_ALL=$__io_fr_lc
    __io_fr_got=${#__io_fr_o[@]}
    if (( __io_fr_got )); then eval "$3=\"\${__io_fr_o[*]}\""; else eval "$3="; fi
    [[ $# -eq 3 ]] || eval "$4=\$__io_fr_got"
    (( __io_fr_got > 0 || 10#$2 == 0 ))
}
