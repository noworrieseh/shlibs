# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.pwd

test_pwd() {
    assert_out "$(pwd -P)" 'fs.path.pwd'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 50 'fs.path.pwd'
}
