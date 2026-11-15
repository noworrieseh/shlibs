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
test_hex_round_trip() {
    pure_bash || return 0
    local -a a b
    local hex= v i
    # every byte value, 600 bytes: crosses the 8-byte and 256-digit steps of __crypto_hex2b
    i=0; while [ "$i" -lt 600 ]; do printf -v v '%02x' $((i * 7 & 255)); hex=$hex$v; i=$((i + 1)); done
    __crypto_hex2b "$hex" a; assert_eq 600 "${#a[@]}"; assert_eq "0 7 14" "${a[*]:0:3}"; assert_eq 97 "${a[599]}"
    __crypto_b2hex a v; assert_eq "$hex" "$v"
    __crypto_hex2b "0A 0b
Ff" a; assert_eq "10 11 255" "${a[*]}"                              # blanks and capitals
    assert_rc 1 "__crypto_hex2b abc a"; assert_rc 1 "__crypto_hex2b zz a"
    __crypto_hex2b "" a; assert_eq 0 "${#a[@]}"; __crypto_b2hex a v; assert_eq "" "$v"
    b=(256 -1 5); __crypto_b2hex b v; assert_eq 00ff05 "$v"         # values outside 0-255 are masked
    __crypto_b2esc b v; assert_eq '\x00\xff\x05' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "crypto.util"; }
