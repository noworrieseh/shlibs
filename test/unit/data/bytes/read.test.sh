# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.read
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

setup() { printf 'a\0b\351\n\0' >bin; : >empty; }
test_reads_every_byte() { data.array.global A; data.bytes.read bin A; assert_eq "97|0|98|233|10|0|" "$(contents A)"; }
test_matches_od() {
    data.array.global A
    head -c 300 /dev/urandom >rnd
    data.bytes.read rnd A
    want=$(od -An -v -tu1 rnd | tr -s ' \n' '  ' | sed 's/^ //; s/ $//')
    data.array.join A ' ' got
    assert_eq "$want" "$got"
}
test_nuls_high_bytes_and_trailing_newlines() {
    data.array.global A
    printf 'a\0b \n\377\n\n\0\n\n' >tail.bin
    data.bytes.read tail.bin A; assert_eq "97|0|98|32|10|255|10|10|0|10|10|" "$(contents A)"
}
test_empty_file() { data.array.global A; data.bytes.read empty A; data.array.length A n; assert_eq 0 "$n"; }
test_missing_file() { data.array.global A; assert_rc 1 "data.bytes.read nope A"; assert_rc 1 "data.bytes.read . A"; }
test_bad_arguments() { assert_rc 2 "data.bytes.read bin"; assert_rc 2 "data.bytes.read bin 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global A
    case $TEST_SHELL in
        dash|ksh) _budget=10000 _n=20 ;;   # od: one process
        *) _budget=500 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "data.bytes.read bin A"
}
