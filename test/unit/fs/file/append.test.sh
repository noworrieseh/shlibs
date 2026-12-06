# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.append

test_append() {
    fs.file.append f 'a'
    fs.file.append f 'b
'
    assert_eq 'ab' "$(cat f)"
}

test_failures() {
    run "fs.file.append /nonexistent/dir/f x"
    assert_eq 1 "$RC"; assert_eq "" "$ERR"
    assert_rc 2 "fs.file.append f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'fs.file.append f x'
}
