# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# See _fix.  ksh93's arithmetic is a long double, a plain double on arm64: integers are exact only up to
# 2^53, so a 64-bit word cannot live in one $(( )) as it does in the other shells.  In ksh93 the value
# inside m.fix is therefore the type's value itself, as canonical decimal text (an i64 or u64 of any of
# its 2^64 values, -9223372036854775808 included, is exact as text), and the code that needs its bits
# works on two 32-bit halves (__m_fix_halves, __m_fix_unhalves) or on m._nat naturals.  Narrower types
# are the same numbers they are everywhere: below 2^32, exact.
#
# Replaced here: __m_fix_minword (plain -9223372036854775808: ksh reads the text exactly), __m_fix_word
# (nothing to rewrite), __m_fix_in (64-bit values parsed into canonical decimal text), __m_fix_out (the
# value is already decimal text).  __m_fix_pattern and __m_fix_unpattern keep the default's meaning: for
# 64 bits the "pattern" is the value itself.  Added: __m_fix_halves SIGNED V H L (the 64-bit pattern of V
# as two unsigned 32-bit halves), __m_fix_unhalves SIGNED H L OUT (two halves back to an i64 or u64),
# __m_fix_reword FROM TO V OUT (the same 64 bits read as the other signedness: 1 i64, 0 u64).
#
# A word (m.fix.toword, m.fix.fromword, the _fast variants) has the same text as in the other shells, the
# signed 64-bit integer with the value's bits, except that -2^63 is the plain number: ksh93 never reads
# a 64-bit word in arithmetic (that would round it), and its own code takes it apart as text.

__m_fix_minword() {
    eval "$1=-9223372036854775808"
}

__m_fix_word() { :; }

__m_fix_out() {
    eval "$4=\$3"
}

# __m_fix_in BITS SIGNED X OUT   X (a decimal literal or 0x and at most BITS/4 hex digits) as the type's
# value in canonical decimal text; status 2 when X is not a value of the type
__m_fix_in() {
    local __mfk_x=$3 __mfk_n= __mfk_c __mfk_h __mfk_l __mfk_v
    case $__mfk_x in
        0x*|0X*)
            __mfk_x=${__mfk_x#0[xX]}
            case $__mfk_x in ''|*[!0123456789abcdefABCDEF]*) return 2 ;; esac
            __mfk_x=${__mfk_x#"${__mfk_x%%[!0]*}"}
            [ ${#__mfk_x} -le $(($1 / 4)) ] || return 2
            if [ "$1" -lt 64 ]; then
                __mfk_v=$((0x${__mfk_x:-0}))
                if [ "$2" = 1 ] && [ "$__mfk_v" -ge $((1 << ($1 - 1))) ]; then
                    __mfk_v=$((__mfk_v - (1 << $1)))
                fi
                eval "$4=\$__mfk_v"
                return 0
            fi
            if [ ${#__mfk_x} -gt 8 ]; then
                __mfk_h=${__mfk_x%????????}
                __mfk_l=$((0x${__mfk_x#"$__mfk_h"})) __mfk_h=$((0x$__mfk_h))
            else
                __mfk_h=0 __mfk_l=$((0x${__mfk_x:-0}))
            fi
            __m_fix_unhalves "$2" "$__mfk_h" "$__mfk_l" "$4"
            return 0
            ;;
        -*) __mfk_n=- __mfk_x=${__mfk_x#-} ;;
        +*) __mfk_x=${__mfk_x#+} ;;
    esac
    case $__mfk_x in ''|*[!0123456789]*) return 2 ;; esac
    __mfk_x=${__mfk_x#"${__mfk_x%%[!0]*}"}
    __mfk_x=${__mfk_x:-0}
    if [ "$1" -lt 64 ]; then
        [ ${#__mfk_x} -le 10 ] || return 2
        __mfk_v=$__mfk_n$__mfk_x
        if [ "$2" = 1 ]; then
            [ "$__mfk_v" -ge $((-(1 << ($1 - 1)))) ] && [ "$__mfk_v" -lt $((1 << ($1 - 1))) ] || return 2
        else
            [ "$__mfk_v" -ge 0 ] && [ "$__mfk_v" -lt $((1 << $1)) ] || return 2
        fi
        eval "$4=\$((__mfk_v))"
        return 0
    fi
    [ ${#__mfk_x} -le 20 ] || return 2
    if [ "$2" = 0 ]; then
        [ -z "$__mfk_n" ] || [ "$__mfk_x" = 0 ] || return 2
        [ ${#__mfk_x} -lt 20 ] || { __m_nat_cmp "$__mfk_x" 18446744073709551615 __mfk_c; [ "$__mfk_c" -le 0 ]; } || return 2
    elif [ ${#__mfk_x} -ge 19 ]; then
        if [ -n "$__mfk_n" ]; then
            __m_nat_cmp "$__mfk_x" 9223372036854775808 __mfk_c
        else
            __m_nat_cmp "$__mfk_x" 9223372036854775807 __mfk_c
        fi
        [ "$__mfk_c" -le 0 ] || return 2
    fi
    [ "$__mfk_x" != 0 ] || __mfk_n=
    eval "$4=\$__mfk_n\$__mfk_x"
}

# __m_fix_halves SIGNED V H L   the 64-bit pattern of the value V (canonical decimal text of an i64 or a
# u64) as two unsigned 32-bit halves: V = H * 2^32 + L for V >= 0, two's complement for V < 0.  More
# than 15 digits are split as A * 10^15 + B, and 10^15 = 232830 * 2^32 + 2764472320, so
# A * 2764472320 + B (below 2^53, A at most 18446) carries into H and is L's source.
__m_fix_halves() {
    local __mfj_v=${2#-} __mfj_a __mfj_t __mfj_h __mfj_l
    if [ ${#__mfj_v} -gt 15 ]; then
        __mfj_a=${__mfj_v%???????????????}
        __mfj_t=$(( (__mfj_a * 2764472320) + 1${__mfj_v#"$__mfj_a"} - 1000000000000000 ))
        __mfj_h=$(( (__mfj_a * 232830) + (__mfj_t / 4294967296) )) __mfj_l=$(( __mfj_t % 4294967296 ))
    else
        __mfj_h=$(( __mfj_v / 4294967296 )) __mfj_l=$(( __mfj_v % 4294967296 ))
    fi
    case $2 in
        -*)
            if [ "$__mfj_l" -eq 0 ]; then
                __mfj_h=$(( (4294967296 - __mfj_h) % 4294967296 ))
            else
                __mfj_l=$((4294967296 - __mfj_l)) __mfj_h=$((4294967295 - __mfj_h))
            fi
            ;;
    esac
    eval "$3=\$__mfj_h $4=\$__mfj_l"
}

# __m_fix_unhalves SIGNED H L OUT   the value whose 64-bit pattern is H:L, as i64 (SIGNED 1) or u64.  For
# H of 2^21 or more, H * 2^32 + L is (H * 4294) * 10^6 + (H * 967296 + L), each part below 2^53.
__m_fix_unhalves() {
    local __mfu2_h=$2 __mfu2_l=$3 __mfu2_n= __mfu2_r __mfu2_c
    if [ "$1" = 1 ] && [ "$__mfu2_h" -ge 2147483648 ]; then
        # negative: the magnitude is the two's complement of H:L
        __mfu2_n=-
        if [ "$__mfu2_l" -eq 0 ]; then
            __mfu2_h=$((4294967296 - __mfu2_h))
        else
            __mfu2_l=$((4294967296 - __mfu2_l)) __mfu2_h=$((4294967295 - __mfu2_h))
        fi
    fi
    if [ "$__mfu2_h" -lt 2097152 ]; then
        __mfu2_r=$(( (__mfu2_h * 4294967296) + __mfu2_l ))
        [ "$__mfu2_r" != 0 ] || __mfu2_n=
    else
        __mfu2_c=$(( (__mfu2_h * 967296) + __mfu2_l ))
        __mfu2_r=$(( 1000000 + (__mfu2_c % 1000000) ))
        __mfu2_r=$(( (__mfu2_h * 4294) + (__mfu2_c / 1000000) ))${__mfu2_r#1}
    fi
    eval "$4=\$__mfu2_n\$__mfu2_r"
}

# __m_fix_base NAME   define NAME_base as a copy of the default's NAME, before a .ksh file replaces NAME and
# calls the copy for what it leaves to the default (as lib/shlibs/printf.ksh does).  A function with
# `local` lines is a wrapper and a body NAME__sk (lib/shlibs/source.ksh), and a replacement with its own
# `local` lines redefines that body, so the body is copied too and the copied wrapper calls the copy.
__m_fix_base() {
    __mfbz_t=$(typeset -f "$1__sk") && eval "$1_base__sk${__mfbz_t#"$1__sk"}"
    __mfbz_t=$(typeset -f "$1")
    __mfbz_t=${__mfbz_t#"$1"}
    eval "$1_base${__mfbz_t//"$1__sk"/"$1_base__sk"}"
    unset __mfbz_t
}

__m_fix_reword() {
    local __mfw2_h __mfw2_l __mfw2_c=1
    case $1:$3 in
        1:-*) ;;
        0:???????????????????*) __m_nat_cmp "$3" 9223372036854775807 __mfw2_c ;;
        *) __mfw2_c=0 ;;
    esac
    if [ "$1" = "$2" ] || [ "$__mfw2_c" -le 0 ]; then
        eval "$4=\$3"
        return
    fi
    __m_fix_halves "$1" "$3" __mfw2_h __mfw2_l
    __m_fix_unhalves "$2" "$__mfw2_h" "$__mfw2_l" "$4"
}
