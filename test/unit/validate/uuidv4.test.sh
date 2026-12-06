# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.uuidv4 550e8400-e29b-41d4-a716-446655440000'
    assert_ok 'validate.uuidv4 urn:uuid:550e8400-e29b-41d4-b716-446655440000'
    assert_ok 'validate.uuidv4 550e8400e29b41d4a716446655440000'
}

test_rejects() {
    assert_fails 'validate.uuidv4 550e8400-e29b-11d4-a716-446655440000' '[version]'
    assert_fails 'validate.uuidv4 550e8400-e29b-41d4-6716-446655440000' '[variant]'
}

test_args() {
    assert_rc 2 'validate.uuidv4'
    assert_rc 2 'validate.uuidv4 1 2'
}

test_perf() { assert_perf 500 200 'validate.uuidv4 550e8400-e29b-41d4-a716-446655440000'; }
