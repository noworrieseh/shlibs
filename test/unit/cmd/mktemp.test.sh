# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.mktemp

test_template() {
    cmd.mktemp --var f "$TEST_DIR/job.XXXXXX"
    assert_eq 0 $?
    case $f in "$TEST_DIR"/job.??????) ;; *) fail "name [$f]" ;; esac
    assert_file "$f"
    assert_eq "-rw-------" "$(ls -l "$f" | cut -c1-10)"
}

test_p_directory() {
    cmd.mktemp --var f -p "$TEST_DIR" run.XXXXXXXX
    case $f in "$TEST_DIR"/run.????????) ;; *) fail "name [$f]" ;; esac
    TMPDIR=$TEST_DIR
    cmd.mktemp --var f -p '' x.XXXX
    case $f in "$TEST_DIR"/x.????) ;; *) fail "empty -p uses TMPDIR [$f]" ;; esac
    unset TMPDIR
}

test_default_name() {
    TMPDIR=$TEST_DIR
    cmd.mktemp --var f
    case $f in "$TEST_DIR"/tmp.????????*) ;; *) fail "default [$f]" ;; esac
    unset TMPDIR
}

test_t_as_this_system() {
    TMPDIR=$TEST_DIR
    case $(uname) in
        Darwin|*BSD) cmd.mktemp --var f -t pre; case $f in "$TEST_DIR"/pre.????????) ;; *) fail "-t PREFIX [$f]" ;; esac ;;
        *)           cmd.mktemp --var f -t pre.XXXX; case $f in "$TEST_DIR"/pre.????) ;; *) fail "-t [$f]" ;; esac ;;
    esac
    unset TMPDIR
}

test_dry_run_creates_nothing() {
    cmd.mktemp --var f -u "$TEST_DIR/u.XXXXXX"
    assert_fails "[ -e '$f' ]"
}

test_directory() {
    case $TEST_SHELL in
        zsh) cmd.mktemp --var d -d "$TEST_DIR/w.XXXXXX"
             assert_ok "[ -d '$d' ]"
             assert_eq "drwx------" "$(ls -ld "$d" | cut -c1-10)" ;;
        *)   run "cmd.mktemp -d '$TEST_DIR/w.XXXXXX'"
             assert_eq 2 "$RC" "no mkdir builtin: -d is not supported"
             assert_contains "$ERR" "not supported" ;;
    esac
}

test_every_call_gives_a_new_name() {
    cmd.mktemp --var a "$TEST_DIR/n.XXXXXX"; cmd.mktemp --var b "$TEST_DIR/n.XXXXXX"
    assert_ne "$a" "$b"
}

test_prints_the_path() { run "cmd.mktemp '$TEST_DIR/p.XXXXXX'"; assert_file "$OUTL"; }

test_the_callers_umask_and_options_are_kept() {
    u=$(umask)
    set +C
    cmd.mktemp --var f "$TEST_DIR/k.XXXXXX"
    assert_eq "$u" "$(umask)"
    case $- in *C*) fail "noclobber left on" ;; esac
}

test_errors() {
    assert_rc 1 "cmd.mktemp -q /nonexistent/dir/x.XXXXXX"
    assert_rc 1 "cmd.mktemp -q -p '$TEST_DIR' a/b.XXXX"
    assert_rc 2 "cmd.mktemp --suffix=.x '$TEST_DIR/s.XXXX' 2>/dev/null"
    assert_rc 2 "cmd.mktemp --var 'bad name'"
}

# ---- performance ------------------------------------------------------------

# one subshell per try (noclobber with umask 077)
test_perf() {
    assert_perf 10000 20 'cmd.mktemp --var f "$TEST_DIR/q.XXXXXXXX"'
}
