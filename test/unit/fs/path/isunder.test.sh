# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.isunder

test_inside() {
    assert_ok "fs.path.isunder /a/b /a"
    assert_ok "fs.path.isunder /a/b/c/ /a/b"
    assert_ok "fs.path.isunder /a /a"
    assert_ok "fs.path.isunder /anything /"
    assert_ok "fs.path.isunder /a/x/../b /a"
}

test_outside() {
    assert_fails "fs.path.isunder /ab /a"
    assert_fails "fs.path.isunder /a/b/../../etc /a"
    assert_fails "fs.path.isunder /a /a/b"
    assert_fails "fs.path.isunder '' /a"
    assert_fails "fs.path.isunder /a ''"
}

test_relative_paths_use_the_working_directory() {
    assert_ok "fs.path.isunder sub/f '$TEST_DIR'"
    assert_fails "fs.path.isunder ../f '$TEST_DIR'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 500 'fs.path.isunder /usr/local/lib /usr/local'
}
