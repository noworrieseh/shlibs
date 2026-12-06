# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_hex() { data.array.global A; data.bytes.fromhex 48690aff A; assert_eq "72|105|10|255|" "$(contents A)"; }
test_upper_case_and_white_space() { data.array.local A; data.bytes.fromhex 'DE AD
 be EF' A; assert_eq "222|173|190|239|" "$(contents A)"; }
test_empty() { data.array.global A; data.bytes.fromhex '' A; data.array.length A n; assert_eq 0 "$n"; }
test_invalid() {
    data.array.declare A keep
    assert_rc 1 "data.bytes.fromhex abc A" "odd"
    assert_rc 1 "data.bytes.fromhex zz A" "not hex"
    assert_rc 1 "data.bytes.fromhex 0x10 A" "prefix"
    assert_eq "keep|" "$(contents A)" "left alone"
}
test_long() {
    data.array.global A
    # 600 bytes of every value: crosses the eight-byte steps and the 256-digit pieces of fromhex.bash/.zsh
    hex= i=0
    while [ "$i" -lt 600 ]; do
        v=$(( (i * 7) & 255 )); set -- 0 1 2 3 4 5 6 7 8 9 a b c d e f
        shift $(( v >> 4 )); h=$1; set -- 0 1 2 3 4 5 6 7 8 9 a b c d e f; shift $(( v & 15 ))
        hex=$hex$h$1 i=$((i + 1))
    done
    data.bytes.fromhex "$hex" A; data.array.length A n; assert_eq 600 "$n"
    data.array.get A 1 v; assert_eq 7 "$v"; data.array.get A 599 v; assert_eq 97 "$v"
    data.bytes.tohex A v; assert_eq "$hex" "$v"
    data.bytes.fromhex ffffffffffffffff80 A; assert_eq "255|255|255|255|255|255|255|255|128|" "$(contents A)" "high bits"
}
test_bad_arguments() { assert_rc 2 "data.bytes.fromhex 00"; assert_rc 2 "data.bytes.fromhex 00 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() { data.array.global A; assert_perf 500 200 "data.bytes.fromhex 0123456789abcdef A"; }
