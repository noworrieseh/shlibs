# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See random.  bash: read -r -d '' -n from /dev/urandom, each NUL counted as a 0; the characters become
# byte values with __data_bytes_codes (data.bytes._common), into a local array assigned once.
shlibs.import data.bytes._common

__data_bytes_random() {
    data.array.isarray "$2" || return 2
    [[ $# -eq 2 ]] || return 2
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    shlibs.isvarname "$2" || return 2
    local __data_bytes_random_lc=${LC_ALL-} LC_ALL=C __data_bytes_random_n=$((10#$1)) __data_bytes_random_c
    local -a __dbrn_o=()
    if (( __data_bytes_random_n > 0 )); then
        [[ -r /dev/urandom ]] || { LC_ALL=$__data_bytes_random_lc; return 1; }
        while (( __data_bytes_random_n > 0 )); do
            IFS= read -r -d '' -n "$__data_bytes_random_n" __data_bytes_random_c || { LC_ALL=$__data_bytes_random_lc; return 1; }
            __data_bytes_codes "$__data_bytes_random_c" __dbrn_o
            __data_bytes_random_n=$(( __data_bytes_random_n - ${#__data_bytes_random_c} ))
            if (( __data_bytes_random_n > 0 )); then
                # read stopped before the count: at a NUL
                __dbrn_o+=(0)
                __data_bytes_random_n=$(( __data_bytes_random_n - 1 ))
            fi
        done </dev/urandom
    fi
    if (( ${#__dbrn_o[@]} )); then eval "$2=(\"\${__dbrn_o[@]}\")"; else eval "$2=()"; fi
    LC_ALL=$__data_bytes_random_lc
}
