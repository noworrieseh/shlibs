# import: crypto.util
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_loaded() {
    if pure_bash; then assert_ok "crypto.util"; else assert_rc 2 "crypto.util"; fi
}
test_native_helpers() {
    pure_bash || return 0
    local -a a b c
    __crypto_hex2b 00ff10 a; __crypto_b2hex a v; assert_eq 00ff10 "$v"
    __crypto_hex2b 0f0f0f b; __crypto_xor a b c; assert_eq "15 240 31" "${c[*]}"
    __crypto_zero 3 a; assert_eq "0 0 0" "${a[*]}"
    __crypto_eq a a; assert_eq 0 $?
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "crypto.util"; }
