# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.float

test_valid() {
    assert_ok 'data.float.isvalid 0'
    assert_ok 'data.float.isvalid -0'
    assert_ok 'data.float.isvalid .5'
    assert_ok 'data.float.isvalid 5.'
    assert_ok 'data.float.isvalid +1.25e-3'
}

test_invalid() {
    assert_fails 'data.float.isvalid ""'
    assert_fails 'data.float.isvalid 1e'
    assert_fails 'data.float.isvalid 1e+'
    assert_fails 'data.float.isvalid 1.2.3'
    assert_fails 'data.float.isvalid 1e2e3'
    assert_fails 'data.float.isvalid abc'
}

test_usage() {
    assert_rc 2 'data.float.isvalid'
    assert_rc 2 'data.float.isvalid 1 2'
}

test_perf() {
    assert_perf 1000 500 'data.float.isvalid 1.5'
}
