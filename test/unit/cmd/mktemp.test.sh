# import: cmd.mktemp

test_creates_a_private_empty_file() {
    cmd.mktemp -p "$TEST_DIR" -v f
    assert_eq 0 $?
    assert_file "$f"
    assert_eq 0 "$(wc -c <"$f" | tr -d ' ')"
    assert_eq "-rw-------" "$(ls -l "$f" | cut -c1-10)"
}
test_directory() {
    cmd.mktemp -d -p "$TEST_DIR" -v d work
    assert_ok "[ -d '$d' ]"
    assert_eq "drwx------" "$(ls -ld "$d" | cut -c1-10)"
    case $d in "$TEST_DIR"/work.*) ;; *) fail "name [$d]" ;; esac
}
test_prefix_and_default_dir() {
    TMPDIR=$TEST_DIR
    cmd.mktemp -v f job
    case $f in "$TEST_DIR"/job.*) ;; *) fail "name [$f]" ;; esac
    cmd.mktemp -v g
    case $g in "$TEST_DIR"/tmp.*) ;; *) fail "default prefix [$g]" ;; esac
    unset TMPDIR
}
test_every_call_gives_a_new_name() {
    cmd.mktemp -p "$TEST_DIR" -v a; cmd.mktemp -p "$TEST_DIR" -v b
    assert_ne "$a" "$b"
}
test_prints_the_path() { run "cmd.mktemp -p '$TEST_DIR'"; assert_file "$OUTL"; }
test_the_callers_umask_and_options_are_kept() {
    u=$(umask)
    set +C
    cmd.mktemp -p "$TEST_DIR" -v f
    assert_eq "$u" "$(umask)"
    case $- in *C*) fail "noclobber left on" ;; esac
}
test_bad_arguments() {
    assert_rc 1 "cmd.mktemp -p /nonexistent/dir"
    assert_rc 2 "cmd.mktemp a/b"
    assert_rc 2 "cmd.mktemp -x"
    assert_rc 2 "cmd.mktemp -v 'bad name'"
    assert_rc 2 "cmd.mktemp a b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 10000 20 "cmd.mktemp -p '$TEST_DIR' -v f"   # one subshell per try
}
