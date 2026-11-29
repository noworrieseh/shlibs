# import: ext.python3.uname

_have() { command -v python3 >/dev/null 2>&1 && command -v uname >/dev/null 2>&1; }

test_each_flag_matches_uname() {
    _have || return 0
    for _f in s m n r; do
        ext.python3.uname "$_f" _o; _rc=$?
        assert_eq 0 "$_rc"
        assert_eq "$(uname -$_f)" "$_o"
    done
}

test_status_1_without_the_tool_and_outvar_cleared() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.python3.uname s _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_the_wrong_argument_count() {
    ext.python3.uname s; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 40000 20 'ext.python3.uname s _o'
}
