# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import m.fix._expr m.fix._arith m.fix._bits

# See _fast.  ksh93 (_fix.ksh): a 64-bit word is text with no expression (_expr.ksh), so i64 and u64
# go to the exact operations, __m_fix_arith in wrap mode and __m_fix_bit, on i64 (a u64 word holds the
# same bits; only a logical shift right needs the u64 value); narrower types evaluate the cached
# template as in the default.
__m_fix_fast2() {
    case $2 in
        i64|u64)
            case $1:$2 in
                *_wrap:*) __m_fix_arith "${1%_wrap}" wrap i64 "$3" "$4" "$5" ;;
                shr:u64)
                    __m_fix_reword 1 0 "$3" "$5"
                    eval "__m_fix_bit shr u64 \"\$$5\" \"\$4\" $5" || return
                    eval "__m_fix_reword 0 1 \"\$$5\" $5"
                    ;;
                *) __m_fix_bit "$1" i64 "$3" "$4" "$5" ;;
            esac
            return
            ;;
    esac
    local __mfx_a=$3 __mfx_b=$4 __mfx_t
    eval "__mfx_t=\${__M_FIX_E_$1_$2-}"
    [ -n "$__mfx_t" ] || __m_fix_cached "$1" "$2" __mfx_t || return 2
    eval "$5=\$(( \$__mfx_t ))"
}

__m_fix_fast1() {
    case $2 in
        i64|u64)
            case $1 in
                neg_wrap) __m_fix_arith neg wrap i64 "$3" "$4" ;;
                *) __m_fix_bit "$1" i64 "$3" "$4" ;;
            esac
            return
            ;;
    esac
    local __mfx_a=$3 __mfx_b=0 __mfx_t
    eval "__mfx_t=\${__M_FIX_E_$1_$2-}"
    [ -n "$__mfx_t" ] || __m_fix_cached "$1" "$2" __mfx_t || return 2
    eval "$4=\$(( \$__mfx_t ))"
}
