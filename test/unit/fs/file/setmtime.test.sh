# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.setmtime
# import: fs.file.mtime

test_set() {
    : >f
    fs.file.setmtime f 784111777; assert_eq 0 $?
    fs.file.mtime f v; assert_eq 784111777 "$v"
    fs.file.setmtime f 1709251199; fs.file.mtime f v; assert_eq 1709251199 "$v"
}
test_errors() {
    assert_rc 1 "fs.file.setmtime missing 0"
    : >f; assert_rc 2 "fs.file.setmtime f x"; assert_rc 2 "fs.file.setmtime f"
}

# ---- performance ------------------------------------------------------------

test_perf() { : >f; assert_perf 10000 20 'fs.file.setmtime f 784111777'; }   # one touch process
