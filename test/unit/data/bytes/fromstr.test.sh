# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.fromstr
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_ascii() { data.array.global A; data.bytes.fromstr 'Hi
' A; assert_eq "72|105|10|" "$(contents A)"; }
test_utf8_gives_its_bytes() { data.array.global A; LC_ALL=en_US.UTF-8; data.bytes.fromstr 'é€' A; unset LC_ALL; assert_eq "195|169|226|130|172|" "$(contents A)"; }
test_high_bytes_are_not_negative() { data.array.global A; data.bytes.fromstr "$(printf '\377\200')" A; assert_eq "255|128|" "$(contents A)"; }
test_specials() { data.array.global A; data.bytes.fromstr ' *$' A; assert_eq "32|42|36|" "$(contents A)"; }
test_empty() { data.array.global A; data.bytes.fromstr '' A; data.array.length A n; assert_eq 0 "$n"; }
test_bad_arguments() { assert_rc 2 "data.bytes.fromstr x"; assert_rc 2 "data.bytes.fromstr x 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global A
    case $TEST_SHELL in
        dash|ksh) _budget=10000 _n=20 ;;   # od: one process
        *) _budget=500 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "data.bytes.fromstr 'hello world' A"
}
