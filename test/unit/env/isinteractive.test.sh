# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.isinteractive

test_script_is_not_interactive() {
    assert_fails "env.isinteractive"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'env.isinteractive'
}
