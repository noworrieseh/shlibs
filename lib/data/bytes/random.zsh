# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See random.  zsh: sysread (zsh/system) from /dev/urandom until COUNT bytes have come, then
# data.bytes.fromstr's one printf for them.  Without zsh/system the default (od) is used.
zmodload -F zsh/system b:sysread 2>/dev/null || return 1
shlibs.import data.bytes.fromstr

__data_bytes_random() {
    data.array.isarray "$2" || return 2
    [[ $# -eq 2 ]] || return 2
    case $1 in ''|*[^0123456789]*) return 2 ;; esac
    shlibs.isvarname "$2" || return 2
    local LC_ALL=C __dbrn_d= __dbrn_c
    local -i __dbrn_n=$(( 10#$1 )) __dbrn_fd
    if (( __dbrn_n > 0 )); then
        [[ -r /dev/urandom ]] || return 1
        exec {__dbrn_fd}</dev/urandom || return 1
        while (( ${#__dbrn_d} < __dbrn_n )); do
            sysread -i $__dbrn_fd -s $(( __dbrn_n - ${#__dbrn_d} )) __dbrn_c || break
            __dbrn_d+=$__dbrn_c
        done
        exec {__dbrn_fd}<&-
        (( ${#__dbrn_d} == __dbrn_n )) || return 1
    fi
    data.bytes.fromstr "$__dbrn_d" "$2"
}
