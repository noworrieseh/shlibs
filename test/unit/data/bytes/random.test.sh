# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.random
# import: data.bytes.valid
# import: data.array

test_count() { data.array.global R; for n in 0 1 16 300; do data.bytes.random $n R; data.array.length R k; assert_eq $n "$k" "count $n"; done; }
test_bytes() { data.array.global R; data.bytes.random 64 R; assert_ok "data.bytes.valid R"; }
test_two_calls_differ() { data.array.local A B; data.bytes.random 16 A; data.bytes.random 16 B; data.array.join A , a; data.array.join B , b; assert_ne "$a" "$b"; }
test_bad_arguments() { assert_rc 2 "data.bytes.random x R"; assert_rc 2 "data.bytes.random -1 R"; assert_rc 2 "data.bytes.random 4 'bad name'"; assert_rc 2 "data.bytes.random 4"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global R
    case $TEST_SHELL in
        dash|zsh|ksh) _budget=10000 _n=20 ;;   # od: one process
        *) _budget=1000 _n=100 ;;
    esac
    assert_perf "$_budget" "$_n" "data.bytes.random 16 R"
}
