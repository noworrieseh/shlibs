# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map

setup() { data.map.declare T; data.map.set T a true; data.map.set T b false; data.map.set T e ""; data.map.set T c ' true'; data.map.set T u 'TRUE'; }

test_true_value() { assert_ok 'data.map.istrue T a'; }
test_false_value() { assert_rc 1 'data.map.istrue T b'; }
test_missing_key() { assert_rc 1 'data.map.istrue T nosuch'; }
test_empty_value() { assert_rc 1 'data.map.istrue T e'; }
test_only_the_exact_word() {
    assert_rc 1 'data.map.istrue T c'
    assert_rc 1 'data.map.istrue T u'
}
test_wrong_arguments() {
    assert_rc 2 'data.map.istrue T'
    assert_rc 2 'data.map.istrue T a true'
    assert_rc 2 "data.map.istrue 'bad name' a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=250 ;;
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 500 'data.map.istrue T a'
}
