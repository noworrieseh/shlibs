# import: cmd.touch

test_creates_missing_files() {
    cmd.touch a 'b c'
    assert_file a
    assert_file 'b c'
    assert_eq 0 "$(wc -c < a | tr -d ' ')"
}

test_existing_file_gets_new_time_and_keeps_content() {
    printf 'keep' > f
    touch -t 202001010000 f
    cmd.touch f
    assert_eq keep "$(cat f)"
    case $(uname) in Darwin) y=$(stat -f %Sm -t %Y f) ;; *) y=$(date -r f +%Y) ;; esac
    assert_ne 2020 "$y"
}

test_no_create() {
    cmd.touch -c nosuch
    assert_eq 0 $?
    assert_fails "[ -e nosuch ]"
}

test_failures() {
    run "cmd.touch /nonexistent/dir/f ok"
    assert_eq 1 "$RC"
    assert_eq "" "$ERR"
    assert_file ok
    assert_rc 2 "cmd.touch"
    assert_rc 2 "cmd.touch -x f"
}

# ---- performance ------------------------------------------------------------

# creating a file runs no process
test_perf() {
    assert_perf 500 200 'cmd.touch "new$RANDOM"'
}
