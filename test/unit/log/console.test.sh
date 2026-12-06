# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

test_writes_to_stderr() {
    run 'log.console ignored "a line"'
    assert_eq "a line" "${ERR%
}"
    assert_empty "$OUT"
}

test_is_the_stderr_logger() {
    SHLIBS_LOG=info
    run 'log.info via-console'
    assert_contains "$ERR" via-console
    SHLIBS_LOG=
}

test_perf() {
    assert_perf 100 500 'log.console "" x 2>/dev/null'
}
