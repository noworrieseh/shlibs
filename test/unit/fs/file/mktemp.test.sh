# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.mktemp

test_in_tmpdir() {
    TMPDIR=$TEST_DIR/
    fs.file.mktemp job.XXXXXX f; assert_eq 0 $?
    case $f in "$TEST_DIR"/job.??????) ;; *) fail "name [$f]" ;; esac
    assert_file "$f"
    assert_eq "-rw-------" "$(ls -l "$f" | cut -c1-10)"
    unset TMPDIR
}
test_path_template() {
    mkdir "$TEST_DIR/sub"
    fs.file.mktemp "$TEST_DIR/sub/x.XXXX" f; assert_eq 0 $?
    case $f in "$TEST_DIR"/sub/x.????) ;; *) fail "name [$f]" ;; esac
    assert_file "$f"
    fs.file.mktemp ./rel.XXXXXX f; assert_eq 0 $?
    case $f in ./rel.??????) ;; *) fail "relative [$f]" ;; esac
    assert_file "$TEST_DIR/${f#./}"
}
test_directory() {
    fs.file.mktemp -d "$TEST_DIR/w.XXXXXX" d; assert_eq 0 $?
    assert_ok "[ -d '$d' ]"
    assert_eq "drwx------" "$(ls -ld "$d" | cut -c1-10)"
}
test_dry_run_creates_nothing() {
    fs.file.mktemp -u "$TEST_DIR/u.XXXXXX" f; assert_eq 0 $?
    case $f in "$TEST_DIR"/u.??????) ;; *) fail "name [$f]" ;; esac
    assert_fails "[ -e '$f' ]"
    fs.file.mktemp -du "$TEST_DIR/u.XXXXXX" f; assert_eq 0 $?
    assert_fails "[ -e '$f' ]"
}
test_prints_the_path() { run "fs.file.mktemp '$TEST_DIR/p.XXXXXX'"; assert_eq 0 "$RC"; assert_file "$OUTL"; }
test_every_call_gives_a_new_name() {
    fs.file.mktemp "$TEST_DIR/n.XXXXXX" a; fs.file.mktemp "$TEST_DIR/n.XXXXXX" b
    assert_ne "$a" "$b"
}
# With no X's the template is the name, tried once.
test_no_x() {
    fs.file.mktemp "$TEST_DIR/plain" f; assert_eq 0 $?; assert_eq "$TEST_DIR/plain" "$f"
    f=stale
    fs.file.mktemp "$TEST_DIR/plain" f; assert_eq 1 $? "taken"; assert_eq '' "$f" "OUTVAR emptied"
}
test_the_callers_umask_and_options_are_kept() {
    u=$(umask)
    set +C
    fs.file.mktemp "$TEST_DIR/k.XXXXXX" f
    assert_eq "$u" "$(umask)"
    case $- in *C*) fail "noclobber left on" ;; esac
}
test_failures() {
    f=stale
    fs.file.mktemp /nonexistent/dir/x.XXXXXX f; assert_eq 1 $? "no directory"; assert_eq '' "$f"
    run "fs.file.mktemp -d /nonexistent/dir/x.XXXXXX"
    assert_eq 1 "$RC"; assert_eq '' "$ERR" "nothing printed"
}
test_bad() {
    assert_rc 2 'fs.file.mktemp'
    assert_rc 2 "fs.file.mktemp ''"
    assert_rc 2 "fs.file.mktemp -x '$TEST_DIR/b.XXXX'"
    assert_rc 2 "fs.file.mktemp '$TEST_DIR/b.XXXX' 'bad name'"
    assert_rc 2 "fs.file.mktemp '$TEST_DIR/b.XXXX' v extra"
}

# one subshell per file (noclobber with umask 077); a directory is one mkdir process, none in zsh
test_perf() {
    case $TEST_SHELL in
        zsh) _dir=2000 ;;
        *)   _dir=10000 ;;
    esac
    assert_perf 6000 20 'fs.file.mktemp "$TEST_DIR/q.XXXXXXXX" f' 'file'
    assert_perf "$_dir" 10 'fs.file.mktemp -d "$TEST_DIR/r.XXXXXXXX" d' 'directory'
}
