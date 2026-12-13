# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import m.fix._fix m.fix._conv shell.retvar

# See _arith.  ksh93 (_fix.ksh): values are decimal text and shell arithmetic is exact only below 2^53,
# so the exact result of OP is worked out first, in one $(( )) when every number involved has at most 15
# digits and with m._nat otherwise, and then fitted to the type with m._nat (checked, wrapped modulo
# 2^BITS, or saturated): there is no 64-bit word to wrap on its own.  A divisor below zero is never
# used as one: ksh93u+ (arm64) reports any negative divisor as "divide by zero", so quotients and
# remainders come from the magnitudes (C's rules: the quotient towards zero, the remainder with A's
# sign).
#
# __m_fix_sadd A B OUT    A + B for signed decimal integers of any size
# __m_fix_scmp A B OUT    -1, 0 or 1 for signed decimal integers
# __m_fix_fitx BITS SIGNED MODE R OUT   the exact integer R for the type (status 1: out of range, chk)
__m_fix_sadd() {
    local __mfsa_a=$1 __mfsa_b=$2 __mfsa_c __mfsa_r
    if [ ${#__mfsa_a} -le 15 ] && [ ${#__mfsa_b} -le 15 ]; then
        eval "$3=\$(( __mfsa_a + __mfsa_b ))"
        return 0
    fi
    case $__mfsa_a:$__mfsa_b in
        -*:-*) __m_nat_add "${__mfsa_a#-}" "${__mfsa_b#-}" __mfsa_r; __mfsa_r=-$__mfsa_r ;;
        -*:*|*:-*)
            __m_nat_cmp "${__mfsa_a#-}" "${__mfsa_b#-}" __mfsa_c
            if [ "$__mfsa_c" -ge 0 ]; then
                __m_nat_sub "${__mfsa_a#-}" "${__mfsa_b#-}" __mfsa_r
                case $__mfsa_a in -*) __mfsa_r=-$__mfsa_r ;; esac
            else
                __m_nat_sub "${__mfsa_b#-}" "${__mfsa_a#-}" __mfsa_r
                case $__mfsa_b in -*) __mfsa_r=-$__mfsa_r ;; esac
            fi
            ;;
        *) __m_nat_add "$__mfsa_a" "$__mfsa_b" __mfsa_r ;;
    esac
    [ "$__mfsa_r" != -0 ] || __mfsa_r=0
    eval "$3=\$__mfsa_r"
}

__m_fix_scmp() {
    local __mfsc_c
    case $1:$2 in
        -*:-*) __m_nat_cmp "${2#-}" "${1#-}" __mfsc_c ;;
        -*:*) __mfsc_c=-1 ;;
        *:-*) __mfsc_c=1 ;;
        *) __m_nat_cmp "$1" "$2" __mfsc_c ;;
    esac
    eval "$3=\$__mfsc_c"
}

__m_fix_fitx() {
    if [ "$1" -lt 64 ] && [ ${#4} -le 16 ]; then
        __m_fix_fit "$@"
        return
    fi
    local __mffx_lo __mffx_hi __mffx_c __mffx_r=$4 __mffx_m __mffx_q
    __m_fix_limits "$1" "$2" __mffx_lo __mffx_hi
    __m_fix_scmp "$__mffx_r" "$__mffx_lo" __mffx_c
    if [ "$__mffx_c" -ge 0 ]; then
        __m_fix_scmp "$__mffx_r" "$__mffx_hi" __mffx_c
        [ "$__mffx_c" -le 0 ] && { eval "$5=\$__mffx_r"; return 0; }
        __mffx_c=1
    fi
    case $3 in
        chk) return 1 ;;
        sat) if [ "$__mffx_c" -lt 0 ]; then __mffx_r=$__mffx_lo; else __mffx_r=$__mffx_hi; fi ;;
        wrap)
            case $1 in 8) __mffx_m=256 ;; 16) __mffx_m=65536 ;; 32) __mffx_m=4294967296 ;; *) __mffx_m=18446744073709551616 ;; esac
            __m_nat_divmod "${__mffx_r#-}" "$__mffx_m" __mffx_q __mffx_r
            case $4 in -*) [ "$__mffx_r" = 0 ] || __m_nat_sub "$__mffx_m" "$__mffx_r" __mffx_r ;; esac
            if [ "$2" = 1 ]; then
                __m_nat_cmp "$__mffx_r" "$__mffx_hi" __mffx_c
                if [ "$__mffx_c" -gt 0 ]; then __m_nat_sub "$__mffx_m" "$__mffx_r" __mffx_r; __mffx_r=-$__mffx_r; fi
            fi
            ;;
    esac
    eval "$5=\$__mffx_r"
}

__m_fix_arith() {
    local __mfa_op=$1 __mfa_mode=$2 __mfa_b __mfa_s __mfa_x __mfa_y=0 __mfa_r __mfa_o __mfa_q __mfa_t
    case $__mfa_op in
        neg|abs) __m_dec_clear "$5" ;;
        *) __m_dec_clear "$6" ;;
    esac
    [ $# -ge 2 ] || return 2
    shift 2
    case $__mfa_op in
        neg|abs) [ $# -ge 2 ] && [ $# -le 3 ] || return 2; __mfa_o=$3 ;;
        *) [ $# -ge 3 ] && [ $# -le 4 ] || return 2; __mfa_o=$4 ;;
    esac
    [ -z "$__mfa_o" ] || shlibs.isvarname "$__mfa_o" || return 2
    __m_fix_type "$1" __mfa_b __mfa_s || return 2
    __m_fix_in "$__mfa_b" "$__mfa_s" "$2" __mfa_x || return 2
    case $__mfa_op in
        neg) __mfa_op=sub __mfa_y=$__mfa_x __mfa_x=0 ;;
        abs) case $__mfa_x in -*) __mfa_op=sub __mfa_y=$__mfa_x __mfa_x=0 ;; *) __mfa_op=keep ;; esac ;;
        *) __m_fix_in "$__mfa_b" "$__mfa_s" "$3" __mfa_y || return 2 ;;
    esac
    case $__mfa_op in
        keep) __mfa_r=$__mfa_x ;;
        add) __m_fix_sadd "$__mfa_x" "$__mfa_y" __mfa_r ;;
        sub)
            case $__mfa_y in -*) __mfa_t=${__mfa_y#-} ;; 0) __mfa_t=0 ;; *) __mfa_t=-$__mfa_y ;; esac
            __m_fix_sadd "$__mfa_x" "$__mfa_t" __mfa_r
            ;;
        mul)
            if [ $((${#__mfa_x} + ${#__mfa_y})) -le 15 ]; then
                __mfa_r=$(( __mfa_x * __mfa_y ))
            else
                __m_nat_mul "${__mfa_x#-}" "${__mfa_y#-}" __mfa_r
                case $__mfa_x:$__mfa_y in -*:-*) ;; -*:*|*:-*) [ "$__mfa_r" = 0 ] || __mfa_r=-$__mfa_r ;; esac
            fi
            ;;
        div|rem)
            [ "$__mfa_y" != 0 ] || return 1
            if [ ${#__mfa_x} -le 15 ] && [ ${#__mfa_y} -le 15 ]; then
                __mfa_q=$(( ${__mfa_x#-} / ${__mfa_y#-} )) __mfa_t=$(( ${__mfa_x#-} % ${__mfa_y#-} ))
            else
                __m_nat_divmod "${__mfa_x#-}" "${__mfa_y#-}" __mfa_q __mfa_t
            fi
            if [ "$__mfa_op" = div ]; then
                __mfa_r=$__mfa_q
                case $__mfa_x:$__mfa_y in -*:-*) ;; -*:*|*:-*) [ "$__mfa_r" = 0 ] || __mfa_r=-$__mfa_r ;; esac
            else
                __mfa_r=$__mfa_t
                case $__mfa_x in -*) [ "$__mfa_r" = 0 ] || __mfa_r=-$__mfa_r ;; esac
            fi
            ;;
        *) return 2 ;;
    esac
    __m_fix_fitx "$__mfa_b" "$__mfa_s" "$__mfa_mode" "$__mfa_r" __mfa_r || return 1
    shell.retvar "$__mfa_o" "$__mfa_r"
}
