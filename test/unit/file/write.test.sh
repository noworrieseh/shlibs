# import: file.write
# import: file.read

test_write_exactly() {
    file.write f 'a
b
'
    file.read f s
    assert_eq 'a
b
' "$s"
}

test_replaces_and_empties() {
    file.write f long-content
    file.write f x
    assert_eq x "$(cat f)"
    file.write f ''
    assert_eq 0 "$(wc -c < f | tr -d ' ')"
}

test_failures_are_silent() {
    mkdir d
    run "file.write /nonexistent/dir/f x"
    assert_eq 1 "$RC"; assert_eq "" "$ERR"
    run "file.write d x"
    assert_eq 1 "$RC"; assert_eq "" "$ERR"
    assert_rc 2 "file.write f"
    assert_rc 2 "file.write '' x"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'file.write f "some text"'
}
