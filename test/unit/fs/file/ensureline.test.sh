# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.ensureline
# import: fs.file.read

test_added_once() {
    printf 'a\n' > f
    fs.file.ensureline f 'export X=1'
    fs.file.ensureline f 'export X=1'
    fs.file.read f s
    assert_eq 'a
export X=1
' "$s"
}

test_newline_added_before_when_missing() {
    printf 'a' > f
    fs.file.ensureline f b
    fs.file.read f s
    assert_eq 'a
b
' "$s"
}

test_whole_lines_only() {
    printf 'export X=10\n' > f
    fs.file.ensureline f 'export X=1'
    fs.file.read f s
    assert_eq 'export X=10
export X=1
' "$s"
}

test_present_as_last_line_without_newline() {
    printf 'a\nb' > f
    fs.file.ensureline f b
    fs.file.read f s
    assert_eq 'a
b' "$s"
}

test_glob_characters_are_literal() {
    printf 'abc\n' > f
    fs.file.ensureline f 'a*'
    fs.file.read f s
    assert_eq 'abc
a*
' "$s"
}

test_creates_file() {
    fs.file.ensureline new.txt line
    assert_eq line "$(cat new.txt)"
}

test_failures() {
    assert_rc 1 "fs.file.ensureline /nonexistent/dir/f x"
    assert_rc 2 "fs.file.ensureline f ''"
    assert_rc 2 "fs.file.ensureline f 'two
lines'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf 'a\nb\nc\n' > f
    assert_perf 1000 200 'fs.file.ensureline f b'
}
