# import: ext.python3.stat

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_each_field_of_a_file() {
    _have || return 0
    printf 12345 > "$TEST_DIR/a"; chmod 4751 "$TEST_DIR/a" 2>/dev/null || chmod 751 "$TEST_DIR/a"
    touch -t 200101020304 "$TEST_DIR/a"
    ext.python3.stat size "$TEST_DIR/a" _o; assert_eq 5 "$_o"
    ext.python3.stat nlink "$TEST_DIR/a" _o; assert_eq 1 "$_o"
    ext.python3.stat uid "$TEST_DIR/a" _o; assert_eq "$(id -u)" "$_o"
    ext.python3.stat gid "$TEST_DIR/a" _o; case $_o in [0-9]*) ;; *) fail "gid: $_o" ;; esac
    ext.python3.stat mtime "$TEST_DIR/a" _o; case $_o in [0-9]*) ;; *) fail "mtime: $_o" ;; esac
    ext.python3.stat mode "$TEST_DIR/a" _o; case $_o in 4751|751) ;; *) fail "mode: $_o" ;; esac
}

test_a_symlink_is_described_itself() {
    _have || return 0
    ln -s 0123456789 "$TEST_DIR/l"
    ext.python3.stat size "$TEST_DIR/l" _o
    assert_eq 10 "$_o"
}

test_no_such_file_is_status_3_and_clears_outvar() {
    _have || return 0
    _o=stale
    ext.python3.stat size "$TEST_DIR/none" _o; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_an_unknown_field_is_status_2() {
    ext.python3.stat colour a _o; _rc=$?
    assert_eq 2 "$_rc"
}

test_status_1_without_the_tool_and_outvar_cleared() {
    _none; _o=stale; ext.python3.stat size a _o; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_perf() {
    _have || return 0
    : > "$TEST_DIR/p"
    assert_perf 60000 20 'ext.python3.stat size "$TEST_DIR/p" _o'
}
