# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.istty

test_not_a_tty() {
    assert_fails "env.istty 1 </dev/null >/dev/null"
    assert_fails "env.istty 0 </dev/null"
}

test_bad_fd() {
    assert_rc 2 "env.istty x"
    assert_rc 2 "env.istty 10"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'env.istty 1'
}
