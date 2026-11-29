# import: ext.python3.statall

_have() { command -v python3 >/dev/null 2>&1 && python3 -c 'import os; os.stat(".").st_birthtime' >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_sixteen_words_for_a_file() {
    _have || return 0
    printf 12345 > "$TEST_DIR/a"; chmod 640 "$TEST_DIR/a"
    ext.python3.statall "$TEST_DIR/a" _o; _rc=$?
    assert_eq 0 "$_rc"
    eval "set -- $_o"
    assert_eq 16 "$#"; assert_eq file "$1"; assert_eq 0640 "$2"; assert_eq 5 "$3"
}

test_a_symlink_is_described_itself_unless_L() {
    _have || return 0
    : > "$TEST_DIR/a"; ln -s a "$TEST_DIR/l"
    ext.python3.statall "$TEST_DIR/l" _o; eval "set -- $_o"; assert_eq link "$1"
    ext.python3.statall -L "$TEST_DIR/l" _o; eval "set -- $_o"; assert_eq file "$1"
}

test_a_directory_and_a_fifo() {
    _have || return 0
    mkdir "$TEST_DIR/d"; mkfifo "$TEST_DIR/f"
    ext.python3.statall "$TEST_DIR/d" _o; eval "set -- $_o"; assert_eq dir "$1"
    ext.python3.statall "$TEST_DIR/f" _o; eval "set -- $_o"; assert_eq fifo "$1"
}

test_no_such_file_is_status_3_and_clears_outvar() {
    command -v python3 >/dev/null 2>&1 || return 0
    _o=stale
    ext.python3.statall "$TEST_DIR/none" _o; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_status_1_without_the_tool() {
    _none; _o=stale; ext.python3.statall a _o; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_the_wrong_argument_count() {
    ext.python3.statall a; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    : > "$TEST_DIR/p"
    assert_perf 60000 20 'ext.python3.statall "$TEST_DIR/p" _o'
}
