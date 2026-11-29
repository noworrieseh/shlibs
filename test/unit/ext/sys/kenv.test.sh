# import: ext.sys.kenv

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_the_value_of_the_name() {
    _stub_tool kenv 'echo "$1 $2"; echo extra'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.kenv smbios.system.maker v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_match "$v" '^-q smbios.system.maker'
}

test_printed_when_there_is_no_outvar() {
    _stub_tool kenv 'echo FreeBSD-box'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    _o=$(ext.sys.kenv smbios.system.maker)
    PATH=$_p
    assert_eq FreeBSD-box "$_o"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool kenv 'echo started > "$0.ran"; echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.kenv; _a=$?
    ext.sys.kenv ''; _b=$?
    ext.sys.kenv -a; _c=$?
    ext.sys.kenv 'a b'; _d=$?
    ext.sys.kenv smbios.system.maker 1bad; _e=$?
    ext.sys.kenv smbios.system.maker v extra; _f=$?
    PATH=$_p
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
    [ ! -e "$TEST_DIR/bin/kenv.ran" ] || fail "kenv was started for a bad argument"
}

test_status_1_when_kenv_fails_and_outvar_cleared() {
    _stub_tool kenv 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    v=old
    ext.sys.kenv smbios.system.maker v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _stub_tool kenv 'echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    assert_perf 12000 30 'ext.sys.kenv smbios.system.maker t'
    PATH=$_p
}
