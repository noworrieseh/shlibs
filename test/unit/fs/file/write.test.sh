# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.write
# import: fs.file.read

test_write_exactly() {
    fs.file.write f 'a
b
'
    fs.file.read f s
    assert_eq 'a
b
' "$s"
}

test_replaces_and_empties() {
    fs.file.write f long-content
    fs.file.write f x
    assert_eq x "$(cat f)"
    fs.file.write f ''
    assert_eq 0 "$(wc -c < f | tr -d ' ')"
}

test_failures_are_silent() {
    mkdir d
    run "fs.file.write /nonexistent/dir/f x"
    assert_eq 1 "$RC"; assert_eq "" "$ERR"
    run "fs.file.write d x"
    assert_eq 1 "$RC"; assert_eq "" "$ERR"
    assert_rc 2 "fs.file.write f"
    assert_rc 2 "fs.file.write '' x"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'fs.file.write f "some text"'
}
