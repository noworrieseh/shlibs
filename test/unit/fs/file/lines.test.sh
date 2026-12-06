# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.lines
# import: data.array.length
# import: data.array.get
# import: data.array.join
# import: data.array

test_lines() {
    data.array.global L
    printf 'a\n\n  b c \n' > f
    fs.file.lines f L
    data.array.join L '|' r
    assert_eq 'a||  b c ' "$r"
}

test_last_line_without_newline() {
    data.array.global L
    printf 'a\nb' > f
    fs.file.lines f L
    data.array.length L n
    assert_eq 2 "$n"
    data.array.get L 1 r
    assert_eq b "$r"
}

test_empty_file_and_replacing() {
    data.array.global L
    printf 'x\ny\n' > f; fs.file.lines f L
    : > f; fs.file.lines f L
    data.array.length L n
    assert_eq 0 "$n"
}

test_stdin() {
    data.array.global L
    printf 'p\nq\n' | { fs.file.lines - L; data.array.join L , r; printf '%s' "$r" > out; }
    assert_eq 'p,q' "$(cat out)"
}

test_failures() {
    data.array.global L
    assert_rc 1 "fs.file.lines nosuch L"
    : > f
    assert_rc 2 "fs.file.lines f 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global L
    i=0; while [ $i -lt 20 ]; do printf 'line %s\n' $i; i=$((i + 1)); done > f
    assert_perf 5000 200 'fs.file.lines f L'
}
