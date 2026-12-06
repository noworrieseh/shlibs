# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.dmidecode

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_first_line_that_is_not_a_notice() {
    _stub_tool dmidecode 'printf "# SMBIOS 3.0\nAcme Inc\nsecond\n"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.dmidecode.system_manufacturer v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"; assert_eq 'Acme Inc' "$v"
}

test_semantic_fields_reach_the_right_keywords() {
    _stub_tool dmidecode 'printf "%s" "$2"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.dmidecode.bios_vendor a
    ext.tool.dmidecode.bios_release_date b
    ext.tool.dmidecode.system_serial_number c
    ext.tool.dmidecode.baseboard_asset_tag d
    ext.tool.dmidecode.processor_frequency e
    PATH=$_p
    assert_eq bios-vendor "$a"
    assert_eq bios-release-date "$b"
    assert_eq system-serial-number "$c"
    assert_eq baseboard-asset-tag "$d"
    assert_eq processor-frequency "$e"
}

test_status_1_when_missing_or_silent() {
    mkdir -p "$TEST_DIR/empty"
    _stub_tool dmidecode 'exit 1'
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.tool.dmidecode.system_manufacturer v; _a=$?
    PATH=$TEST_DIR/bin:$_p; v=old; ext.tool.dmidecode.system_manufacturer v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool dmidecode 'echo started > "$0.ran"; echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.dmidecode.system_manufacturer v extra; _a=$?
    ext.tool.dmidecode.system_manufacturer 1bad; _b=$?
    __ext_tool_dmidecode_dmi not_a_field v; _c=$?
    __ext_tool_dmidecode_dmi system_manufacturer v extra extra2; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    [ ! -e "$TEST_DIR/bin/dmidecode.ran" ] || fail "dmidecode was started for a bad argument"
}

test_perf() {
    _stub_tool dmidecode 'echo ACME'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    assert_perf 12000 30 'ext.tool.dmidecode.system_manufacturer t'
    PATH=$_p
}
