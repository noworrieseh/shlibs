# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.tmpdir

test_tmpdir_with_slash_dropped() {
    mkdir t
    TMPDIR=$TEST_DIR/t/
    env.tmpdir d
    assert_eq "$TEST_DIR/t" "$d"
}

test_falls_back_to_tmp() {
    TMPDIR=/nonexistent/dir
    env.tmpdir d
    assert_eq /tmp "$d"
    unset TMPDIR
    env.tmpdir d
    assert_eq /tmp "$d"
}

test_bad_outvar() {
    assert_rc 2 "env.tmpdir 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'env.tmpdir d'
}
