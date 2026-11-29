# import: ext.sys.getconf

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_matches_getconf() {
    ext.sys.getconf LONG_BIT v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "$(getconf LONG_BIT)" "$v"
}

test_printed_when_there_is_no_outvar() {
    assert_eq "$(getconf PAGESIZE)" "$(ext.sys.getconf PAGESIZE)"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool getconf 'echo started > "$0.ran"; echo 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.getconf; _a=$?
    ext.sys.getconf ''; _b=$?
    ext.sys.getconf -a; _c=$?
    ext.sys.getconf '1X'; _d=$?
    ext.sys.getconf 'A B'; _e=$?
    ext.sys.getconf LONG_BIT 1bad; _f=$?
    ext.sys.getconf LONG_BIT v extra; _g=$?
    PATH=$_p
    assert_eq 2222222 "$_a$_b$_c$_d$_e$_f$_g"
    [ ! -e "$TEST_DIR/bin/getconf.ran" ] || fail "getconf was started for a bad argument"
}

test_status_3_for_a_name_getconf_does_not_know() {
    v=old
    ext.sys.getconf NO_SUCH_NAME_AT_ALL v; _rc=$?
    assert_eq 3 "$_rc"
    assert_eq '' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.sys.getconf LONG_BIT t'
}
