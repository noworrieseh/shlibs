# import: file.read

test_trailing_newlines_are_kept() {
    printf 'a\n\nb\n\n' > f
    file.read f s
    assert_eq 'a

b

' "$s"
}

test_last_line_without_newline() {
    printf 'a\nb' > f
    file.read f s
    assert_eq 'a
b' "$s"
}

test_empty_file() {
    : > f
    s=x; file.read f s
    assert_eq "" "$s"
}

test_spaces_backslashes_and_tabs_kept() {
    printf '  lead\\n\ttab  \n' > f
    file.read f s
    assert_eq "$(printf '  lead\\n\ttab  \nX')" "${s}X"
}

test_prints_exactly() {
    printf 'a\n\n' > f
    run 'file.read f'
    assert_eq "$(printf 'a\n\nX')" "${OUT}X"
}

test_stdin() {
    file.read - s <<'EOF'
from stdin
EOF
    assert_eq 'from stdin
' "$s"
}

test_failures() {
    mkdir d
    assert_rc 1 "file.read nosuch s"
    assert_rc 1 "file.read d s"
    assert_rc 1 "file.read '' s"
    : > f
    assert_rc 2 "file.read f 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    i=0; while [ $i -lt 20 ]; do printf 'line %s of the test file\n' $i; i=$((i + 1)); done > f
    assert_perf 2500 200 'file.read f v'
}
