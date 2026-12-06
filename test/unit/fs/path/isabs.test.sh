# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.isabs

test_absolute() {
    assert_ok "fs.path.isabs /"
    assert_ok "fs.path.isabs /a/b"
    assert_ok "fs.path.isabs //a"
}

test_relative() {
    assert_fails "fs.path.isabs a"
    assert_fails "fs.path.isabs ./a"
    assert_fails "fs.path.isabs '~/a'"
    assert_fails "fs.path.isabs ''"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'fs.path.isabs /a/b'
}
