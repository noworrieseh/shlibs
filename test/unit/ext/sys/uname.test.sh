# import: ext.sys.uname

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_each_flag_matches_uname() {
    for _f in s m n r; do
        ext.sys.uname "$_f" v; _rc=$?
        assert_eq 0 "$_rc"
        assert_eq "$(uname -$_f)" "$v"
    done
}

test_printed_when_there_is_no_outvar() {
    assert_eq "$(uname -s)" "$(ext.sys.uname s)"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool uname 'echo started > "$0.ran"; echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.uname; _a=$?
    ext.sys.uname x; _b=$?
    ext.sys.uname -s; _c=$?
    ext.sys.uname s 1bad; _d=$?
    ext.sys.uname s v extra; _e=$?
    PATH=$_p
    assert_eq 22222 "$_a$_b$_c$_d$_e"
    [ ! -e "$TEST_DIR/bin/uname.ran" ] || fail "uname was started for a bad argument"
}

test_status_3_when_uname_says_nothing_and_outvar_cleared() {
    _stub_tool uname 'exit 1'
    _stub_tool perl 'exit 1'; _stub_tool python3 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    v=old
    ext.sys.uname m v; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"
    assert_eq '' "$v"
}

test_falls_through_to_perl_or_python3_when_uname_fails() {
    command -v perl >/dev/null 2>&1 || command -v python3 >/dev/null 2>&1 || return 0
    _stub_tool uname 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    v=old
    ext.sys.uname m v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    [ -n "$v" ] || fail "no answer"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.sys.uname m t'
}
