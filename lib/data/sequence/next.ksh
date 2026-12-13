# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base
shlibs.import m.fix._arith

# See next.  ksh93 (each.ksh): a cursor whose numbers have at most 15 digits is the default's; a longer
# one is compared and stepped with exact decimal arithmetic (m.fix's __m_fix_scmp and __m_fix_sadd).
__m_fix_base __data_sequence_next

__data_sequence_next() {
    [ $# -eq 2 ] && shlibs.isvarname "$1" "$2" && [ "$1" != "$2" ] || return 2
    local __dsn_s __dsn_c __dsn_e __dsn_t __dsn_d=1 __dsn_k
    eval "__dsn_s=\${$1-}"
    case $__dsn_s in ''|*[!0123456789' '-]*) return 2 ;; esac
    __dsn_c=${__dsn_s%% *}; __dsn_s=${__dsn_s#* }
    __dsn_e=${__dsn_s%% *}; __dsn_t=${__dsn_s#* }
    if [ ${#__dsn_c} -le 16 ] && [ ${#__dsn_e} -le 16 ] && [ ${#__dsn_t} -le 16 ]; then
        __data_sequence_next_base "$@"
        return
    fi
    case $__dsn_t in -*) __dsn_d=-1 ;; esac
    __m_fix_scmp "$__dsn_c" "$__dsn_e" __dsn_k
    [ "$__dsn_k" != "$__dsn_d" ] || { eval "unset $1"; return 1; }
    __m_fix_sadd "$__dsn_c" "$__dsn_t" __dsn_s
    shell.retvar "$1" "$__dsn_s $__dsn_e $__dsn_t"
    shell.retvar "$2" "$__dsn_c"
}
