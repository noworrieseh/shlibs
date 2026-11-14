# import: file.writelines
# import: file.lines
# import: file.read
# import: array.declare
# import: array.join

test_roundtrip() {
    array.declare A one '' '  three '
    file.writelines f A
    file.read f s
    assert_eq "$(printf 'one\n\n  three \nX')" "${s}X"
    file.lines f B
    array.join B '|' r
    assert_eq 'one||  three ' "$r"
}

test_empty_array_empties_the_file() {
    printf 'old\n' > f
    array.declare E
    file.writelines f E
    assert_eq 0 "$(wc -c < f | tr -d ' ')"
}

test_failures() {
    array.declare A x
    assert_rc 1 "file.writelines /nonexistent/dir/f A"
    assert_rc 2 "file.writelines f 'bad name'"
    assert_rc 2 "file.writelines f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare A a b c d e
    assert_perf 1000 500 'file.writelines f A'
}
