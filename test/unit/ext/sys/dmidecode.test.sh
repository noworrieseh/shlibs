# import: ext.sys.dmidecode

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_the_first_line_that_is_not_a_notice() {
    _stub_tool dmidecode 'printf "# SMBIOS 3.0 present\n# more\nACME Inc.\nsecond\n"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.dmidecode system-manufacturer v; _rc=$?
    _o=$(ext.sys.dmidecode system-manufacturer)
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 'ACME Inc.' "$v"
    assert_eq 'ACME Inc.' "$_o"
}

test_the_keyword_reaches_the_tool() {
    _stub_tool dmidecode 'echo "$1 $2"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.dmidecode system-product-name v
    PATH=$_p
    assert_eq '-s system-product-name' "$v"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool dmidecode 'echo started > "$0.ran"; echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.dmidecode; _a=$?
    ext.sys.dmidecode ''; _b=$?
    ext.sys.dmidecode -t; _c=$?
    ext.sys.dmidecode 'System Manufacturer'; _d=$?
    ext.sys.dmidecode system-manufacturer 1bad; _e=$?
    ext.sys.dmidecode system-manufacturer v extra; _f=$?
    PATH=$_p
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
    [ ! -e "$TEST_DIR/bin/dmidecode.ran" ] || fail "dmidecode was started for a bad argument"
}

test_status_3_when_it_fails_or_says_nothing_and_outvar_cleared() {
    _stub_tool dmidecode 'echo "# no permission"; exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    v=old
    ext.sys.dmidecode system-manufacturer v; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"
    assert_eq '' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _stub_tool dmidecode 'echo ACME'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    assert_perf 12000 30 'ext.sys.dmidecode system-manufacturer t'
    PATH=$_p
}
