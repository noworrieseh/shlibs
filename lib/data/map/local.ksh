# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See local.  As lib/data/array/local.ksh: a real local through shlibs.source's frame (lib/shlibs/source.ksh)
# of the function that runs it, the old NAME saved there as `typeset -p` text and put back on return;
# then NAME is made an empty map.  Outside any frame it is just an empty global map.
__data_map_local() {
    [ $# -ge 1 ] || return 2
    for __dmlo_n in "$@"; do shlibs.isvarname "$__dmlo_n" || return 2; done
    for __dmlo_n in "$@"; do
        if (( __sk_d > 0 )); then
            __sk_nm[__sk_n]=$__dmlo_n __sk_v[__sk_n]=$(typeset -p "$__dmlo_n") __sk_s[__sk_n++]=p
        fi
        unset "$__dmlo_n"
        typeset -A "$__dmlo_n"
    done
    return 0
}
