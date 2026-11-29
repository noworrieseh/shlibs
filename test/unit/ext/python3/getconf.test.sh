# import: ext.python3.getconf

_have() { command -v python3 >/dev/null 2>&1 && command -v getconf >/dev/null 2>&1; }

test_sysconf_names_match_getconf() {
    _have || return 0
    for _n in _NPROCESSORS_ONLN PAGE_SIZE PAGESIZE ARG_MAX OPEN_MAX CLK_TCK; do
        _e=$(getconf "$_n" 2>/dev/null) || continue
        ext.python3.getconf "$_n" _o; _rc=$?
        [ "$_rc" = 1 ] && continue
        assert_eq 0 "$_rc"; assert_eq "$_e" "$_o"
    done
}

test_a_name_that_is_not_a_sysconf_variable_is_status_1() {
    _have || return 0
    _o=stale
    ext.python3.getconf LONG_BIT _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
    ext.python3.getconf NO_SUCH_NAME _o; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.python3.getconf PAGE_SIZE _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_the_wrong_argument_count() {
    ext.python3.getconf PAGE_SIZE; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 60000 20 'ext.python3.getconf PAGE_SIZE _o'
}
