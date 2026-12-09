# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See local.  ksh93 has no `local`: shlibs.source emulates it with frames (lib/shlibs/source.ksh), and a
# function with a data.array.local line gets one even when it has no `local` line.  This function has no
# `local` of its own, so it runs in that frame: for each NAME it saves `typeset -p NAME` there (marked p;
# __shlibs_kleave unsets NAME and remakes it from that text when the function returns), then makes NAME
# an empty array.  So the array is local as in bash and zsh, and a global of the same name comes back.
# Outside any frame (at the top level) NAME is just made an empty global array.  About 25 us a NAME.
__data_array_local() {
    [ $# -ge 1 ] || return 2
    for __dalo_n in "$@"; do shlibs.isvarname "$__dalo_n" || return 2; done
    for __dalo_n in "$@"; do
        if (( __sk_d > 0 )); then
            __sk_nm[__sk_n]=$__dalo_n __sk_v[__sk_n]=$(typeset -p "$__dalo_n") __sk_s[__sk_n++]=p
        fi
        unset "$__dalo_n"
        typeset -a "$__dalo_n"
    done
    return 0
}
