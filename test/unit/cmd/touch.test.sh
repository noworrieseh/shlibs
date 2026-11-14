# import: cmd.touch

test_creates_missing_files() {
    cmd.touch a 'b c'
    assert_file a
    assert_file 'b c'
    assert_eq 0 "$(wc -c < a | tr -d ' ')"
}

test_no_create() {
    cmd.touch -c nosuch
    assert_eq 0 $?
    assert_fails "[ -e nosuch ]"
}

test_existing_file_is_not_possible_in_shell_code() {
    printf 'keep' > f
    run "cmd.touch f"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "not supported"
    assert_eq keep "$(cat f)"
}

test_failures() {
    run "cmd.touch /nonexistent/dir/f ok"
    assert_eq 1 "$RC"
    assert_file ok
    assert_rc 2 "cmd.touch"
    assert_rc 2 "cmd.touch -m f 2>/dev/null"
}

# ---- performance ------------------------------------------------------------

# creating a file runs no process
test_perf() {
    assert_perf 1000 200 'cmd.touch "new$RANDOM"'
}
