# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.bytes.tostr
# import: data.bytes.fromstr
# import: data.array

test_string() { data.array.declare A 72 105 10; data.bytes.tostr A v; assert_eq "Hi
" "$v"; }
test_round_trip() { data.array.global A; s="$(printf 'a\001\377%%\\b*')"; data.bytes.fromstr "$s" A; data.bytes.tostr A v; assert_eq "$s" "$v"; }
test_nul_is_status_1() { data.array.declare A 65 0 66; assert_rc 1 "data.bytes.tostr A v"; }
test_empty() { data.array.declare A; data.bytes.tostr A v; assert_eq '' "$v"; }
test_bad_arguments() { data.array.declare B x; assert_rc 2 "data.bytes.tostr B"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare A 104 101 108 108 111
    case $TEST_SHELL in
        dash) _budget=2500 ;;   # the shell-code shlibs.printf
        *) _budget=1000 ;;   # about 250 us
    esac
    assert_perf "$_budget" 200 "data.bytes.tostr A v"
}
