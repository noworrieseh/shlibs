# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: math
# import: data.array

test_values() {
    math.median 3 1 2 r; assert_eq 2 "$r"
    math.median 4 1 3 2 r; assert_eq 2.5 "$r"
    math.median 5 r; assert_eq 5 "$r"
    math.median -1 0 1 r; assert_eq 0 "$r"
    math.median 9 1 r; assert_eq 5 "$r"
}

test_array() {
    data.array.global V
    data.array.append V 3 1 2
    math.median V r; assert_eq 2 "$r"
    data.array.undeclare V
}

test_errors() {
    assert_rc 1 'math.median 1 1.2.3'
    assert_rc 2 'math.median'
    assert_rc 1 'math.median 1 "bad name"'
}

test_print() {
    assert_out 2 'math.median 3 1 2'
}

test_perf() {
    # Sorting needs data.array; its emulated form in sh (and bash 3) costs more per call.
    case $TEST_SHELL in
        bash)  local budget=5000 ;;
        zsh)   local budget=5000 ;;
        *)     local budget=10000 ;;
    esac
    assert_perf "$budget" 100 'math.median 3 1 2 r'
}
