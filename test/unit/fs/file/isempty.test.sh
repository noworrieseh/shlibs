# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.isempty

test_files() {
    : > empty; printf 'x' > full
    assert_ok "fs.file.isempty empty"
    assert_fails "fs.file.isempty full"
}

test_directories() {
    mkdir e d h dd
    : > d/x; : > h/.hidden; : > dd/..odd
    assert_ok "fs.file.isempty e"
    assert_ok "fs.file.isempty e/"
    assert_fails "fs.file.isempty d"
    assert_fails "fs.file.isempty h"
    assert_fails "fs.file.isempty dd"
}

test_missing_and_usage() {
    assert_fails "fs.file.isempty nosuch"
    assert_rc 2 "fs.file.isempty ''"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    mkdir e
    assert_perf 500 500 'fs.file.isempty e'
}
