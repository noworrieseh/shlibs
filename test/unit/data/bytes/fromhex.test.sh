# import: data.bytes.fromhex
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_hex() { data.bytes.fromhex 48690aff A; assert_eq "72|105|10|255|" "$(contents A)"; }
test_upper_case_and_white_space() { data.bytes.fromhex 'DE AD
 be EF' A; assert_eq "222|173|190|239|" "$(contents A)"; }
test_empty() { data.bytes.fromhex '' A; data.array.length A n; assert_eq 0 "$n"; }
test_invalid() {
    data.array.declare A keep
    assert_rc 1 "data.bytes.fromhex abc A" "odd"
    assert_rc 1 "data.bytes.fromhex zz A" "not hex"
    assert_rc 1 "data.bytes.fromhex 0x10 A" "prefix"
    assert_eq "keep|" "$(contents A)" "left alone"
}
test_bad_arguments() { assert_rc 2 "data.bytes.fromhex 00"; assert_rc 2 "data.bytes.fromhex 00 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 500 200 "data.bytes.fromhex 0123456789abcdef A"; }
