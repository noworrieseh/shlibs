# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: is

test_values() {
    assert_ok 'is.mac 00:1A:2B:3C:4D:5E'
    assert_ok 'is.mac 00-1A-2B-3C-4D-5E'
    assert_ok 'is.mac 001A.2B3C.4D5E'
    assert_ok 'is.mac 001A2B3C4D5E'
}

test_rejects() {
    for s in 00:1A-2B:3C:4D:5E 00:1A:2B:3C:4D 001A.2B3C.4D 001A2B3C4D5G ''; do
        assert_fails "is.mac '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'is.mac'
    assert_rc 2 'is.mac 1 2'
}

test_perf() { assert_perf 250 500 'is.mac 00:1A:2B:3C:4D:5E'; }
