# import: file.append

test_append() {
    file.append f 'a'
    file.append f 'b
'
    assert_eq 'ab' "$(cat f)"
}

test_failures() {
    run "file.append /nonexistent/dir/f x"
    assert_eq 1 "$RC"; assert_eq "" "$ERR"
    assert_rc 2 "file.append f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'file.append f x'
}
