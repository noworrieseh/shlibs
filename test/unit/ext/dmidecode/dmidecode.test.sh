# import: ext.dmidecode.dmidecode

test_first_line_that_is_not_a_notice() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\nprintf "# SMBIOS 3.0\\nAcme Inc\\nsecond\\n"\n' > "$TEST_DIR/bin/dmidecode"; chmod +x "$TEST_DIR/bin/dmidecode"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.dmidecode.dmidecode system-manufacturer v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"; assert_eq 'Acme Inc' "$v"
}

test_status_1_when_missing_or_silent() {
    mkdir -p "$TEST_DIR/empty" "$TEST_DIR/bin"; printf '#!/bin/sh\nexit 1\n' > "$TEST_DIR/bin/dmidecode"; chmod +x "$TEST_DIR/bin/dmidecode"
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.dmidecode.dmidecode x v; _a=$?
    PATH=$TEST_DIR/bin:$_p; v=old; ext.dmidecode.dmidecode x v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.dmidecode.dmidecode x; _a=$?
    assert_eq 2 "$_a"
}

test_perf() {
    assert_perf 12000 30 'ext.dmidecode.dmidecode x t'
}
