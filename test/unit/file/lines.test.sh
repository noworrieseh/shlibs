# import: file.lines
# import: array.length
# import: array.get
# import: array.join

test_lines() {
    printf 'a\n\n  b c \n' > f
    file.lines f L
    array.join L '|' r
    assert_eq 'a||  b c ' "$r"
}

test_last_line_without_newline() {
    printf 'a\nb' > f
    file.lines f L
    array.length L n
    assert_eq 2 "$n"
    array.get L 1 r
    assert_eq b "$r"
}

test_empty_file_and_replacing() {
    printf 'x\ny\n' > f; file.lines f L
    : > f; file.lines f L
    array.length L n
    assert_eq 0 "$n"
}

test_stdin() {
    printf 'p\nq\n' | { file.lines - L; array.join L , r; printf '%s' "$r" > out; }
    assert_eq 'p,q' "$(cat out)"
}

test_failures() {
    assert_rc 1 "file.lines nosuch L"
    : > f
    assert_rc 2 "file.lines f 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    i=0; while [ $i -lt 20 ]; do printf 'line %s\n' $i; i=$((i + 1)); done > f
    assert_perf 5000 200 'file.lines f L'
}
