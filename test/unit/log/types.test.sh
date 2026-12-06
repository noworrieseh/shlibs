# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

test_builtin() {
    assert_out "console file fd" 'log.types' 
}

test_usage() {
    assert_rc 2 'log.types a b'
    assert_rc 2 'log.types 1bad'
}

test_perf() {
    assert_perf 50 500 'log.types v'
}
