# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# m._nat for ksh93 (see _nat for the helpers and their arguments).  ksh93 does arithmetic in floating
# point, a long double, which on arm64 is a plain double: an integer is exact only up to 2^53 (about
# 9.007 * 10^15), and a larger one is rounded.  This variant keeps every intermediate below that: one
# $(( )) up to 15 digits instead of 18, comparisons of 14 digits at a time ("1" + 14 digits), and the
# chunked loops on 6-digit chunks instead of 9 (a chunk times a chunk, or a chunk times a number below
# 2^32, plus a carry, stays below 2^53).  Algorithm D normalises the divisor so its first 6 digits are
# at least 5*10^5 and estimates each quotient chunk from 12 digits.  The helpers that only cut strings
# (norm, rep, head, split) are the default's, unchanged.

__m_nat_norm() {
    local __mnn_s=${1#"${1%%[!0]*}"}
    eval "$2=\${__mnn_s:-0}"
}

__m_nat_rep() {
    local __mnr_n=$2 __mnr_c=$1 __mnr_r=
    while [ "$__mnr_n" -gt 0 ]; do
        [ $((__mnr_n % 2)) -eq 0 ] || __mnr_r=$__mnr_r$__mnr_c
        __mnr_n=$((__mnr_n / 2))
        [ "$__mnr_n" -eq 0 ] || __mnr_c=$__mnr_c$__mnr_c
    done
    eval "$3=\$__mnr_r"
}

__m_nat_head() {
    local __mnh_t
    case $2 in
        1) __mnh_t=${1#?} ;; 2) __mnh_t=${1#??} ;; 3) __mnh_t=${1#???} ;; 4) __mnh_t=${1#????} ;;
        5) __mnh_t=${1#?????} ;; 6) __mnh_t=${1#??????} ;; 7) __mnh_t=${1#???????} ;;
        8) __mnh_t=${1#????????} ;; 9) __mnh_t=${1#?????????} ;; 10) __mnh_t=${1#??????????} ;;
        11) __mnh_t=${1#???????????} ;; 12) __mnh_t=${1#????????????} ;;
        13) __mnh_t=${1#?????????????} ;; 14) __mnh_t=${1#??????????????} ;;
        15) __mnh_t=${1#???????????????} ;; 16) __mnh_t=${1#????????????????} ;;
        17) __mnh_t=${1#?????????????????} ;; *) __mnh_t=${1#??????????????????} ;;
    esac
    eval "$3=\${1%\"\$__mnh_t\"}"
}

__m_nat_split() {
    local __mnx_s=$1 __mnx_k=$2 __mnx_t __mnx_r=
    while [ "$__mnx_k" -ge 9 ]; do
        __mnx_t=${__mnx_s%?????????}
        __mnx_r=${__mnx_s#"$__mnx_t"}$__mnx_r
        __mnx_s=$__mnx_t
        __mnx_k=$((__mnx_k - 9))
    done
    case $__mnx_k in
        0) __mnx_t=$__mnx_s ;; 1) __mnx_t=${__mnx_s%?} ;; 2) __mnx_t=${__mnx_s%??} ;;
        3) __mnx_t=${__mnx_s%???} ;; 4) __mnx_t=${__mnx_s%????} ;; 5) __mnx_t=${__mnx_s%?????} ;;
        6) __mnx_t=${__mnx_s%??????} ;; 7) __mnx_t=${__mnx_s%???????} ;; 8) __mnx_t=${__mnx_s%????????} ;;
    esac
    __mnx_r=${__mnx_s#"$__mnx_t"}$__mnx_r
    eval "$3=\$__mnx_t $4=\$__mnx_r"
}

__m_nat_cmp() {
    local __mnc_a=$1 __mnc_b=$2 __mnc_ta __mnc_tb __mnc_x __mnc_y __mnc_r=0
    if [ ${#__mnc_a} -ne ${#__mnc_b} ]; then
        if [ ${#__mnc_a} -gt ${#__mnc_b} ]; then __mnc_r=1; else __mnc_r=-1; fi
    elif [ "$__mnc_a" != "$__mnc_b" ]; then
        while :; do
            if [ ${#__mnc_a} -le 14 ]; then
                if (( 1$__mnc_a > 1$__mnc_b )); then __mnc_r=1; else __mnc_r=-1; fi
                break
            fi
            __mnc_ta=${__mnc_a#??????????????}
            __mnc_tb=${__mnc_b#??????????????}
            __mnc_x=${__mnc_a%"$__mnc_ta"}
            __mnc_y=${__mnc_b%"$__mnc_tb"}
            if [ "$__mnc_x" != "$__mnc_y" ]; then
                if (( 1$__mnc_x > 1$__mnc_y )); then __mnc_r=1; else __mnc_r=-1; fi
                break
            fi
            __mnc_a=$__mnc_ta __mnc_b=$__mnc_tb
        done
    fi
    eval "$3=\$__mnc_r"
}

__m_nat_add() {
    if [ ${#1} -le 15 ] && [ ${#2} -le 15 ]; then
        eval "$3=\$(( $1 + $2 ))"
        return 0
    fi
    local __mna_a=$1 __mna_b=$2 __mna_x __mna_y __mna_t __mna_c=0 __mna_r=
    while [ -n "$__mna_a$__mna_b" ]; do
        if [ ${#__mna_a} -gt 6 ]; then
            __mna_t=${__mna_a%??????}; __mna_x=$((1${__mna_a#"$__mna_t"} - 1000000)); __mna_a=$__mna_t
        else
            __mna_x=${__mna_a:-0}; __mna_a=
        fi
        if [ ${#__mna_b} -gt 6 ]; then
            __mna_t=${__mna_b%??????}; __mna_y=$((1${__mna_b#"$__mna_t"} - 1000000)); __mna_b=$__mna_t
        else
            __mna_y=${__mna_b:-0}; __mna_b=
        fi
        __mna_x=$((__mna_x + __mna_y + __mna_c))
        __mna_c=$((__mna_x / 1000000))
        __mna_t=$(((__mna_x % 1000000) + 1000000))
        __mna_r=${__mna_t#1}$__mna_r
    done
    [ "$__mna_c" -eq 0 ] || __mna_r=$__mna_c$__mna_r
    __m_nat_norm "$__mna_r" "$3"
}

__m_nat_sub() {
    if [ ${#1} -le 15 ]; then
        eval "$3=\$(( $1 - $2 ))"
        return 0
    fi
    local __mns_a=$1 __mns_b=$2 __mns_x __mns_y __mns_t __mns_c=0 __mns_r=
    while [ -n "$__mns_a" ]; do
        if [ ${#__mns_a} -gt 6 ]; then
            __mns_t=${__mns_a%??????}; __mns_x=$((1${__mns_a#"$__mns_t"} - 1000000)); __mns_a=$__mns_t
        else
            __mns_x=$__mns_a; __mns_a=
        fi
        if [ ${#__mns_b} -gt 6 ]; then
            __mns_t=${__mns_b%??????}; __mns_y=$((1${__mns_b#"$__mns_t"} - 1000000)); __mns_b=$__mns_t
        else
            __mns_y=${__mns_b:-0}; __mns_b=
        fi
        __mns_x=$((__mns_x - __mns_y - __mns_c))
        if [ "$__mns_x" -lt 0 ]; then __mns_x=$((__mns_x + 1000000)); __mns_c=1; else __mns_c=0; fi
        __mns_t=$((__mns_x + 1000000))
        __mns_r=${__mns_t#1}$__mns_r
    done
    __m_nat_norm "$__mns_r" "$3"
}

__m_nat_mulsmall() {
    if [ $((${#1} + ${#2})) -le 15 ]; then
        eval "$3=\$(( $1 * $2 ))"
        return 0
    fi
    if [ "$2" = 0 ]; then eval "$3=0"; return 0; fi
    local __mnm_a=$1 __mnm_n=$2 __mnm_x __mnm_t __mnm_c=0 __mnm_r=
    while [ -n "$__mnm_a" ]; do
        if [ ${#__mnm_a} -gt 6 ]; then
            __mnm_t=${__mnm_a%??????}; __mnm_x=$((1${__mnm_a#"$__mnm_t"} - 1000000)); __mnm_a=$__mnm_t
        else
            __mnm_x=$__mnm_a; __mnm_a=
        fi
        __mnm_x=$(((__mnm_x * __mnm_n) + __mnm_c))
        __mnm_c=$((__mnm_x / 1000000))
        __mnm_t=$(((__mnm_x % 1000000) + 1000000))
        __mnm_r=${__mnm_t#1}$__mnm_r
    done
    [ "$__mnm_c" -eq 0 ] || __mnm_r=$__mnm_c$__mnm_r
    __m_nat_norm "$__mnm_r" "$3"
}

__m_nat_mul() {
    if [ $((${#1} + ${#2})) -le 15 ]; then
        eval "$3=\$(( $1 * $2 ))"
        return 0
    fi
    if [ "$1" = 0 ] || [ "$2" = 0 ]; then eval "$3=0"; return 0; fi
    if [ ${#1} -le 9 ]; then __m_nat_mulsmall "$2" "$1" "$3"; return 0; fi
    if [ ${#2} -le 9 ]; then __m_nat_mulsmall "$1" "$2" "$3"; return 0; fi
    # schoolbook on 6-digit chunks held in numbered locals (__mnu_a0 is the lowest chunk of A)
    local __mnu_s=$1 __mnu_t __mnu_na=0 __mnu_nb=0 __mnu_i __mnu_j __mnu_k __mnu_x __mnu_r=
    while [ -n "$__mnu_s" ]; do
        if [ ${#__mnu_s} -gt 6 ]; then
            __mnu_t=${__mnu_s%??????}; eval "local __mnu_a$__mnu_na=\$((1\${__mnu_s#\"\$__mnu_t\"} - 1000000))"; __mnu_s=$__mnu_t
        else
            eval "local __mnu_a$__mnu_na=\$__mnu_s"; __mnu_s=
        fi
        __mnu_na=$((__mnu_na + 1))
    done
    __mnu_s=$2
    while [ -n "$__mnu_s" ]; do
        if [ ${#__mnu_s} -gt 6 ]; then
            __mnu_t=${__mnu_s%??????}; eval "local __mnu_b$__mnu_nb=\$((1\${__mnu_s#\"\$__mnu_t\"} - 1000000))"; __mnu_s=$__mnu_t
        else
            eval "local __mnu_b$__mnu_nb=\$__mnu_s"; __mnu_s=
        fi
        eval "local __mnu_c$__mnu_nb=0"
        __mnu_nb=$((__mnu_nb + 1))
    done
    __mnu_i=0
    while [ "$__mnu_i" -lt "$__mnu_na" ]; do
        eval "__mnu_x=\$__mnu_a$__mnu_i"
        __mnu_k=0 __mnu_j=0
        if [ "$__mnu_x" -ne 0 ]; then
            while [ "$__mnu_j" -lt "$__mnu_nb" ]; do
                __mnu_t=$((__mnu_i + __mnu_j))
                eval "__mnu_k=\$(( __mnu_c$__mnu_t + (__mnu_x * __mnu_b$__mnu_j) + __mnu_k )); __mnu_c$__mnu_t=\$((__mnu_k % 1000000)); __mnu_k=\$((__mnu_k / 1000000))"
                __mnu_j=$((__mnu_j + 1))
            done
        fi
        eval "local __mnu_c$((__mnu_i + __mnu_nb))=\$__mnu_k"
        __mnu_i=$((__mnu_i + 1))
    done
    __mnu_i=$((__mnu_na + __mnu_nb - 1))
    while [ "$__mnu_i" -ge 0 ]; do
        eval "__mnu_t=\$((__mnu_c$__mnu_i + 1000000))"
        __mnu_r=$__mnu_r${__mnu_t#1}
        __mnu_i=$((__mnu_i - 1))
    done
    __m_nat_norm "$__mnu_r" "$3"
}

# the chunk loop of a division: pad A on the left to a multiple of 6 digits and take 6 at a time
# (the remainder, below N < 10^9, times 10^6 plus a chunk stays below 10^15)
__m_nat_divsmall() {
    if [ ${#1} -le 15 ]; then
        eval "$3=\$(( $1 / $2 )) $4=\$(( $1 % $2 ))"
        return 0
    fi
    local __mnd_a=$1 __mnd_n=$2 __mnd_x __mnd_t __mnd_r=0 __mnd_q=
    case $((${#__mnd_a} % 6)) in
        1) __mnd_a=00000$__mnd_a ;; 2) __mnd_a=0000$__mnd_a ;; 3) __mnd_a=000$__mnd_a ;;
        4) __mnd_a=00$__mnd_a ;; 5) __mnd_a=0$__mnd_a ;;
    esac
    while [ -n "$__mnd_a" ]; do
        __mnd_t=${__mnd_a#??????}
        __mnd_x=$((1${__mnd_a%"$__mnd_t"} - 1000000))
        __mnd_a=$__mnd_t
        __mnd_x=$(((__mnd_r * 1000000) + __mnd_x))
        __mnd_r=$((__mnd_x % __mnd_n))
        __mnd_t=$(((__mnd_x / __mnd_n) + 1000000))
        __mnd_q=$__mnd_q${__mnd_t#1}
    done
    __m_nat_norm "$__mnd_q" "$3"
    eval "$4=\$__mnd_r"
}

__m_nat_divmod() {
    if [ ${#1} -le 15 ]; then
        if [ ${#2} -le 15 ]; then
            eval "$3=\$(( $1 / $2 )) $4=\$(( $1 % $2 ))"
        else
            eval "$3=0 $4=\$1"
        fi
        return 0
    fi
    if [ ${#2} -le 9 ]; then
        __m_nat_divsmall "$1" "$2" "$3" "$4"
        return 0
    fi
    local __mnv_c
    __m_nat_cmp "$1" "$2" __mnv_c
    if [ "$__mnv_c" -lt 0 ]; then eval "$3=0 $4=\$1"; return 0; fi
    local __mnv_a __mnv_b __mnv_d __mnv_bt __mnv_k __mnv_r=0 __mnv_q= __mnv_t __mnv_x __mnv_h __mnv_p
    __m_nat_head "$2" 6 __mnv_bt
    __mnv_d=$((1000000 / (__mnv_bt + 1)))
    __m_nat_mulsmall "$1" "$__mnv_d" __mnv_a
    __m_nat_mulsmall "$2" "$__mnv_d" __mnv_b
    __m_nat_head "$__mnv_b" 6 __mnv_bt
    __mnv_k=$((${#__mnv_b} - 6))
    case $((${#__mnv_a} % 6)) in
        1) __mnv_a=00000$__mnv_a ;; 2) __mnv_a=0000$__mnv_a ;; 3) __mnv_a=000$__mnv_a ;;
        4) __mnv_a=00$__mnv_a ;; 5) __mnv_a=0$__mnv_a ;;
    esac
    while [ -n "$__mnv_a" ]; do
        __mnv_t=${__mnv_a#??????}
        __m_nat_norm "$__mnv_r${__mnv_a%"$__mnv_t"}" __mnv_r
        __mnv_a=$__mnv_t
        __mnv_x=0
        if [ ${#__mnv_r} -ge ${#__mnv_b} ]; then
            __m_nat_head "$__mnv_r" $((${#__mnv_r} - __mnv_k)) __mnv_h
            __mnv_x=$((__mnv_h / __mnv_bt))
            [ "$__mnv_x" -le 999999 ] || __mnv_x=999999
            if [ "$__mnv_x" -gt 0 ]; then
                __m_nat_mulsmall "$__mnv_b" "$__mnv_x" __mnv_p
                __m_nat_cmp "$__mnv_p" "$__mnv_r" __mnv_c
                while [ "$__mnv_c" -gt 0 ]; do
                    __mnv_x=$((__mnv_x - 1))
                    __m_nat_sub "$__mnv_p" "$__mnv_b" __mnv_p
                    __m_nat_cmp "$__mnv_p" "$__mnv_r" __mnv_c
                done
                __m_nat_sub "$__mnv_r" "$__mnv_p" __mnv_r
            fi
            __m_nat_cmp "$__mnv_r" "$__mnv_b" __mnv_c
            while [ "$__mnv_c" -ge 0 ]; do
                __mnv_x=$((__mnv_x + 1))
                __m_nat_sub "$__mnv_r" "$__mnv_b" __mnv_r
                __m_nat_cmp "$__mnv_r" "$__mnv_b" __mnv_c
            done
        fi
        __mnv_t=$((__mnv_x + 1000000))
        __mnv_q=$__mnv_q${__mnv_t#1}
    done
    __m_nat_norm "$__mnv_q" "$3"
    if [ "$__mnv_d" -eq 1 ]; then
        eval "$4=\$__mnv_r"
    else
        __m_nat_divsmall "$__mnv_r" "$__mnv_d" __mnv_r __mnv_t
        eval "$4=\$__mnv_r"
    fi
}

__m_nat_pow() {
    local __mnp_b=$1 __mnp_n=$2 __mnp_r=1
    case $__mnp_b in
        1) eval "$3=1"; return 0 ;;
        0) [ "$__mnp_n" -eq 0 ] && eval "$3=1" || eval "$3=0"; return 0 ;;
        10) __m_nat_rep 0 "$__mnp_n" __mnp_r; eval "$3=1\$__mnp_r"; return 0 ;;
    esac
    while [ "$__mnp_n" -gt 0 ]; do
        [ $((__mnp_n % 2)) -eq 0 ] || __m_nat_mul "$__mnp_r" "$__mnp_b" __mnp_r
        __mnp_n=$((__mnp_n / 2))
        [ "$__mnp_n" -eq 0 ] || __m_nat_mul "$__mnp_b" "$__mnp_b" __mnp_b
    done
    eval "$3=\$__mnp_r"
}

# __m_nat_isqrt18 N OUT   floor(sqrt(N)) for N < 10^15 here (the name is the default's), in shell
# arithmetic: the square of an estimate stays below 2^53
__m_nat_isqrt18() {
    local __mni_x=1 __mni_y
    if [ "$1" -lt 2 ]; then eval "$2=\$1"; return 0; fi
    while (( __mni_x * __mni_x <= $1 && __mni_x < 47453132 )); do
        __mni_x=$((__mni_x * 2))
    done
    while :; do
        __mni_y=$(((__mni_x + ($1 / __mni_x)) / 2))
        [ "$__mni_y" -lt "$__mni_x" ] || break
        __mni_x=$__mni_y
    done
    eval "$2=\$__mni_x"
}

__m_nat_isqrt() {
    local __mnq_n=$1 __mnq_x __mnq_y __mnq_l __mnq_h __mnq_z __mnq_r
    if [ ${#__mnq_n} -le 15 ]; then
        __m_nat_isqrt18 "$__mnq_n" "$2"
        return 0
    fi
    # estimate from the leading 14 or 15 digits, rounded up so Newton descends to the answer
    __mnq_l=$((${#__mnq_n} - 15))
    if [ $((__mnq_l % 2)) -eq 1 ]; then
        __m_nat_head "$__mnq_n" 14 __mnq_h; __mnq_l=$((__mnq_l + 1))
    else
        __m_nat_head "$__mnq_n" 15 __mnq_h
    fi
    __m_nat_isqrt18 "$__mnq_h" __mnq_x
    __m_nat_rep 0 $((__mnq_l / 2)) __mnq_z
    __mnq_x=$((__mnq_x + 1))$__mnq_z
    while :; do
        __m_nat_divmod "$__mnq_n" "$__mnq_x" __mnq_y __mnq_r
        __m_nat_add "$__mnq_x" "$__mnq_y" __mnq_y
        __m_nat_divsmall "$__mnq_y" 2 __mnq_y __mnq_r
        __m_nat_cmp "$__mnq_y" "$__mnq_x" __mnq_r
        [ "$__mnq_r" -lt 0 ] || break
        __mnq_x=$__mnq_y
    done
    eval "$2=\$__mnq_x"
}
