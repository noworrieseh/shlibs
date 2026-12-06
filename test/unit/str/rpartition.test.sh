# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.rpartition

test_last_delimiter() { str.rpartition a.tar.gz . h t; assert_eq 0 $?; assert_eq a.tar "$h"; assert_eq gz "$t"; }
test_not_found() { str.rpartition abc . h t; assert_eq 1 $?; assert_eq '' "$h"; assert_eq abc "$t"; }
test_delimiter_is_literal() { str.rpartition 'a?b?c' '?' h t; assert_eq 'a?b' "$h"; assert_eq c "$t"; }
test_bad_arguments() { assert_rc 2 "str.rpartition a . h"; assert_rc 2 "str.rpartition a '' h t"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 45 us (two assignments)
    assert_perf 250 500 "str.rpartition a.tar.gz . h t"
}
