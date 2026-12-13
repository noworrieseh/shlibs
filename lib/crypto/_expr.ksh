# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# See _expr.  ksh93's arithmetic is exact only below 2^53 (lib/m/DESIGN.md "ksh93: 53-bit arithmetic"),
# so no fragment may hold a larger value: a 32-bit word shifted left keeps only the bits that stay below
# 2^32 (X&M<<N), a doubled word is the word itself, and the fused rotations of a doubled word are
# written out as rotations of the word.  The 64-bit fragments (rotr64, shr64, load_be64, load_le64)
# have no exact form: status 2 (crypto.hash.sha384 works on 32-bit halves in ksh93).
# __crypto_expr_mask K   (1 << K) - 1 in the caller's __ce_m: folded for a literal K, else as text
__crypto_expr_mask() {
    case $1 in
        [0123456789]|[0123456789][0123456789]) __ce_m=$(( (1 << $1) - 1 )) ;;
        *) __ce_m="((1<<$1)-1)" ;;
    esac
}
__crypto_expr_rotl32() { # X N OUT
    local __ce_r __ce_n __ce_c __ce_m
    [ $# -eq 3 ] && __crypto_expr_xn "$1" "$2" 32 "$3" || return 2
    __crypto_expr_mask "$__ce_c"
    eval "$3=\"(((\$__ce_r&\$__ce_m)<<\$__ce_n)|\$__ce_r>>\$__ce_c)\""
}
__crypto_expr_rotl32_raw() { # X N OUT
    __crypto_expr_rotl32 "$@"
}
__crypto_expr_rotr32() { # X N OUT
    local __ce_r __ce_n __ce_c __ce_m
    [ $# -eq 3 ] && __crypto_expr_xn "$1" "$2" 32 "$3" || return 2
    __crypto_expr_mask "$__ce_n"
    eval "$3=\"(\$__ce_r>>\$__ce_n|((\$__ce_r&\$__ce_m)<<\$__ce_c))\""
}
__crypto_expr_rotr64() { return 2; }
__crypto_expr_shr64() { return 2; }
__crypto_expr_dup32() { # X OUT
    local __ce_r __ce_n __ce_c
    [ $# -eq 2 ] && __crypto_expr_xn "$1" 0 32 "$2" || return 2
    eval "$2=\$__ce_r"
}
# The fused counts are literals, as in the default.
__crypto_expr_rotr32x2() { # D N1 N2 OUT
    local __ce_a __ce_b
    case $2$3 in *[!0123456789]*) return 2 ;; esac
    [ $# -eq 4 ] && __crypto_expr_rotr32 "$1" "$2" __ce_a && __crypto_expr_rotr32 "$1" "$3" __ce_b && shlibs.isvarname "$4" || return 2
    eval "$4=\"(\$__ce_a^\$__ce_b)\""
}
__crypto_expr_rotr32x3() { # D N1 N2 N3 OUT
    local __ce_a __ce_b __ce_d
    case $2$3$4 in *[!0123456789]*) return 2 ;; esac
    [ $# -eq 5 ] && __crypto_expr_rotr32 "$1" "$2" __ce_a && __crypto_expr_rotr32 "$1" "$3" __ce_b &&
        __crypto_expr_rotr32 "$1" "$4" __ce_d && shlibs.isvarname "$5" || return 2
    eval "$5=\"(\$__ce_a^\$__ce_b^\$__ce_d)\""
}
__crypto_expr_load_be64() { return 2; }
__crypto_expr_load_le64() { return 2; }
