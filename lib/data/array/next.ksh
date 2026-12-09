# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See next.  ksh93: native arrays, as next.bash (eval assignments where bash has printf -v).
__data_array_next() {
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$1" "$2" "$3" || return 2
    [ "$1" != "$2" ] && [ "$1" != "$3" ] || return 2     # a result would replace the cursor
    eval "__dane_s=\${$1-}"
    [[ -n $__dane_s ]] || return 2
    __dane_a=${__dane_s% *} __dane_i=${__dane_s#* }
    eval "__dane_n=\${#$__dane_a[@]}"
    if (( __dane_i >= __dane_n )); then
        data.array.isarray "$__dane_a" || return 2
        unset "$1"
        return 1
    fi
    eval "__dane_v=\${$__dane_a[__dane_i]}"
    eval "$1=\"\$__dane_a \$((__dane_i + 1))\"; $2=\$__dane_i; $3=\$__dane_v"
}
