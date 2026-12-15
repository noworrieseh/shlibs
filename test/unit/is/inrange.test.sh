# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is.inrange

test_values() {
    for _n in 0 5 10 65535 000; do :; done
    assert_ok 'is.inrange 0 0 10'
    assert_ok 'is.inrange 5 0 10'
    assert_ok 'is.inrange 10 0 10'
    assert_ok 'is.inrange 65535 0 65535'
}

test_rejects() {
    assert_fails 'is.inrange -1 0 10'
    assert_fails 'is.inrange 11 0 10'
    assert_fails 'is.inrange 01 0 10'
    assert_fails 'is.inrange 00 0 10'
    assert_fails 'is.inrange "" 0 10'
    assert_fails 'is.inrange 1a 0 10'
    assert_fails 'is.inrange " 1" 0 10'
}

test_args() {
    assert_rc 2 'is.inrange 1 0'
    assert_rc 2 'is.inrange 1 0 10 11'
    assert_rc 2 'is.inrange'
}

test_perf() {
    assert_perf 100 200 'is.inrange 443 0 65535'
}
