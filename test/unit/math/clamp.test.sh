# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math

test_values() {
    math.clamp 5 0 10 r; assert_eq 5 "$r"
    math.clamp -5 0 10 r; assert_eq 0 "$r"
    math.clamp 15 0 10 r; assert_eq 10 "$r"
    math.clamp 0.005 .01 1 r; assert_eq .01 "$r"
    math.clamp 10 10 10 r; assert_eq 10 "$r"
}

test_errors() {
    assert_rc 2 'math.clamp 5 10 0'
    assert_rc 1 'math.clamp abc 0 10'
    assert_rc 2 'math.clamp 5 0'
    assert_rc 2 'math.clamp 5 0 10 11 12'
    assert_rc 2 'math.clamp 5 0 10 "bad name"'
}

test_print() {
    assert_out 10 'math.clamp 15 0 10'
}

test_perf() {
    # Three parses per call; bash 3 and sh do them about 40% slower than bash 5 and zsh.
    case $TEST_SHELL in
        bash|zsh) local budget=1000 ;;
        *)        local budget=2000 ;;
    esac
    assert_perf "$budget" 200 'math.clamp 15 0 10 r'
}
