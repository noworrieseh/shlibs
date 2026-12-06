# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    assert_ok 'validate.uuid 550e8400-e29b-41d4-a716-446655440000'
    assert_ok 'validate.uuid 550E8400-E29B-41D4-A716-446655440000'
    assert_ok 'validate.uuid 550e8400e29b41d4a716446655440000'
    assert_ok 'validate.uuid {550e8400-e29b-41d4-a716-446655440000}'
    assert_ok 'validate.uuid urn:uuid:550e8400-e29b-41d4-a716-446655440000'
}

test_rejects() {
    for s in 550e8400-e29b-41d4-a716-44665544000 550e8400-e29b-41d4-a716-4466554400000 \
        550e8400e29b41d4a71644665544000g \
        '{550e8400-e29b-41d4-a716-446655440000' ''; do
        assert_fails "validate.uuid '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.uuid'
    assert_rc 2 'validate.uuid 1 2'
}

test_perf() { assert_perf 500 500 'validate.uuid 550e8400-e29b-41d4-a716-446655440000'; }
