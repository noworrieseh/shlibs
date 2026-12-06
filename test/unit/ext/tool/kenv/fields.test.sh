# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.kenv

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_semantic_fields_reach_the_right_variables() {
    _stub_tool kenv 'printf "%s" "$2"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.kenv.bios_vendor a
    ext.tool.kenv.system_product_name b
    ext.tool.kenv.baseboard_asset_tag c
    ext.tool.kenv.chassis_manufacturer d
    PATH=$_p
    assert_eq smbios.bios.vendor "$a"
    assert_eq smbios.system.product "$b"
    assert_eq smbios.planar.asset_tag "$c"
    assert_eq smbios.chassis.maker "$d"
}

test_the_value() {
    _stub_tool kenv 'echo Maker'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.kenv.system_manufacturer v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"; assert_eq Maker "$v"
}

test_status_1_when_missing_and_3_when_the_variable_is_not_set() {
    mkdir -p "$TEST_DIR/empty"
    _stub_tool kenv 'exit 1'
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.tool.kenv.system_manufacturer v; _a=$?
    PATH=$TEST_DIR/bin:$_p; v=old; ext.tool.kenv.system_manufacturer v; _b=$?
    PATH=$_p
    assert_eq 13 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool kenv 'echo started > "$0.ran"; echo Maker'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.kenv.system_manufacturer v extra; _a=$?
    ext.tool.kenv.bios_version 1bad; _b=$?
    __ext_tool_kenv_dmi not_a_field v; _c=$?
    __ext_tool_kenv_dmi system_manufacturer v extra extra2; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    [ ! -e "$TEST_DIR/bin/kenv.ran" ] || fail "kenv was started for a bad argument"
}

test_perf() {
    _stub_tool kenv 'echo Maker'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    assert_perf 12000 30 'ext.tool.kenv.system_manufacturer t'
    PATH=$_p
}
