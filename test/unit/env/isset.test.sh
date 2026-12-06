# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.isset

test_isset() {
    A=; B=x; unset C
    assert_ok "env.isset A"
    assert_ok "env.isset B"
    assert_fails "env.isset C"
    assert_rc 2 "env.isset 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    A=1
    assert_perf 100 500 'env.isset A'
}
