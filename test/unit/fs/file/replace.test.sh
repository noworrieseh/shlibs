# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.replace
# import: fs.file.read

test_every_occurrence_literal() {
    printf 'a.b a.b axb\n' > f
    fs.file.replace f 'a.b' 'Z' n
    assert_eq 0 $?
    assert_eq 2 "$n"
    assert_eq 'Z Z axb' "$(cat f)"
}

test_glob_and_regex_characters_are_literal() {
    printf '*[x]$HOME\\1\n' > f
    fs.file.replace f '*[x]$HOME' '&\1'
    fs.file.read f s
    assert_eq '&\1\1
' "$s"
}

test_multiline_and_trailing_newlines_kept() {
    printf 'one\ntwo\n\n' > f
    fs.file.replace f 'one
two' 'both'
    fs.file.read f s
    assert_eq 'both

' "$s"
}

test_not_found_leaves_file_alone() {
    printf 'abc\n' > f; chmod 600 f
    n=x
    assert_rc 1 "fs.file.replace f zzz y"
    fs.file.replace f zzz y n
    assert_eq 0 "$n"
    assert_eq abc "$(cat f)"
}

test_failures() {
    assert_rc 1 "fs.file.replace nosuch a b"
    : > f
    assert_rc 2 "fs.file.replace f '' b"
    assert_rc 2 "fs.file.replace f a"
    assert_rc 2 "fs.file.replace f a b 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf 'key=old\nother=1\n' > f
    assert_perf 50000 10 'fs.file.replace f old old'
}
