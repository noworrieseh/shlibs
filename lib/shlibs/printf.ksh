# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# shlibs.printf (see printf): the default shell-code formatter, with exact 64-bit integers.
#
# ksh93 does its arithmetic in long double, which on arm64 (Apple silicon) is a plain double: an integer
# above 2^53 is rounded ($(( 9007199254740993 )) is ...992), and its own printf rounds the same way, so
# neither can format -1 as %u (18446744073709551615) or -9223372036854775807 as %x (8000000000000001).
# So a decimal argument is kept as text (__shlibs_pf_int), and %u %o %x %X of a negative number or of one
# of 16 digits or more are worked out from the text in pieces that stay below 2^53
# (__shlibs_pf_digits).  Everything else is the default's: its functions are kept under _base names.
#
# __shlibs_pf_base NAME   define NAME_base as a copy of the default's NAME, before NAME is replaced here
__shlibs_pf_base() {
    __shlibs_pf_t=$(typeset -f "$1")
    eval "$1_base${__shlibs_pf_t#"$1"}"
}
__shlibs_pf_base __shlibs_pf_int
__shlibs_pf_base __shlibs_pf_digits
unset -f __shlibs_pf_base

# __shlibs_pf_int ARG (see printf): a decimal ARG (blanks, a sign, digits that do not start with 0) is
# kept as text, without its + and with - only when it is not zero; the rest goes to the default.
__shlibs_pf_int() {
    __shlibs_pf_s=${1#"${1%%[![:blank:]]*}"}
    case $__shlibs_pf_s in
        ?([-+])[1-9]*([0-9]))
            __shlibs_pf_n=${__shlibs_pf_s#+}
            return 0
            ;;
        0[0-7]*)
            # ksh93 reads leading-zero arithmetic as decimal; printf integers use octal.
            __shlibs_pf_s=${__shlibs_pf_s#0}
            __shlibs_pf_t=0
            while [ -n "$__shlibs_pf_s" ]; do
                __shlibs_pf_t=$((__shlibs_pf_t * 8 + ${__shlibs_pf_s%"${__shlibs_pf_s#?}"}))
                __shlibs_pf_s=${__shlibs_pf_s#?}
            done
            case $1 in -*) __shlibs_pf_t=-$__shlibs_pf_t ;; esac
            __shlibs_pf_n=$__shlibs_pf_t
            return 0
            ;;
    esac
    __shlibs_pf_int_base "$@"
}

# __shlibs_pf_digits N CONV (see printf).  N below 10^15 and not negative, or CONV d or i: the default.
# Otherwise, for u o x X, the 64-bit value N stands for (2^64 + N when N is negative) is found as two
# 32-bit halves, read from the decimal text six digits at a time (a remainder below 2^32 times 10^6
# stays below 2^53), and written in the base CONV asks for.
__shlibs_pf_digits() {
    case $2:$1 in
        [di]:*|?:?([0-9])?([0-9])?([0-9])?([0-9])?([0-9])?([0-9])?([0-9])?([0-9])?([0-9])?([0-9])?([0-9])?([0-9])?([0-9])?([0-9])?([0-9]))
            __shlibs_pf_digits_base "$@"
            return
            ;;
    esac
    local __pfd_s=${1#-} __pfd_k __pfd_g __pfd_t __pfd_hi=0 __pfd_lo=0 __pfd_a __pfd_b
    while [ -n "$__pfd_s" ]; do
        __pfd_k=$(( ${#__pfd_s} % 6 ))
        [ "$__pfd_k" -gt 0 ] || __pfd_k=6
        __pfd_g=${__pfd_s:0:__pfd_k} __pfd_s=${__pfd_s:__pfd_k}
        __pfd_t=$(( __pfd_lo * 1000000 + 10#$__pfd_g ))
        __pfd_hi=$(( __pfd_hi * 1000000 + __pfd_t / 4294967296 ))
        __pfd_lo=$(( __pfd_t % 4294967296 ))
    done
    case $1 in
        -*)
            if [ "$__pfd_lo" -eq 0 ]; then
                __pfd_hi=$(( (4294967296 - __pfd_hi) % 4294967296 ))
            else
                __pfd_hi=$(( 4294967295 - __pfd_hi )) __pfd_lo=$(( 4294967296 - __pfd_lo ))
            fi
            ;;
    esac
    case $2 in
        u)
            # hi * 2^32 + lo = a * 10^6 + b, with 2^32 = 4294 * 10^6 + 967296
            __pfd_a=$(( __pfd_hi * 4294 )) __pfd_b=$(( __pfd_hi * 967296 + __pfd_lo ))
            __pfd_a=$(( __pfd_a + __pfd_b / 1000000 )) __pfd_b=$(( __pfd_b % 1000000 ))
            if [ "$__pfd_a" -gt 0 ]; then
                __shlibs_pf_r=$(printf '%d%06d' "$__pfd_a" "$__pfd_b")
            else
                __shlibs_pf_r=$__pfd_b
            fi
            ;;
        o)
            # the low 30 bits are ten octal digits; the 34 above them fit in a double
            __pfd_a=$(( (__pfd_lo >> 30) + __pfd_hi * 4 )) __pfd_b=$(( __pfd_lo & 1073741823 ))
            if [ "$__pfd_a" -gt 0 ]; then
                __shlibs_pf_r=$(printf '%o%010o' "$__pfd_a" "$__pfd_b")
            else
                __shlibs_pf_r=$(printf '%o' "$__pfd_b")
            fi
            ;;
        *)
            if [ "$__pfd_hi" -gt 0 ]; then
                __shlibs_pf_r=$(printf "%$2%08$2" "$__pfd_hi" "$__pfd_lo")
            else
                __shlibs_pf_r=$(printf "%$2" "$__pfd_lo")
            fi
            ;;
    esac
}
