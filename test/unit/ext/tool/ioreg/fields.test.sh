# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.ioreg

# _stub_ioreg_lines LINES...: an executable $TEST_DIR/bin/ioreg that prints each LINE on its own line.
_stub_ioreg_lines() {
    mkdir -p "$TEST_DIR/bin"
    {
        printf '#!/bin/sh\nprintf "%%s\\n"'
        for _line do printf " '%s'" "$_line"; done
        printf '\n'
    } > "$TEST_DIR/bin/ioreg"
    chmod +x "$TEST_DIR/bin/ioreg"
}

# _stub_ioreg BODY: an executable $TEST_DIR/bin/ioreg that runs BODY.  Call it before PATH is changed.
_stub_ioreg() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/ioreg"
    chmod +x "$TEST_DIR/bin/ioreg"
}

test_semantic_fields_read_the_platform_properties() {
    _stub_ioreg_lines '    "IOPlatformSerialNumber" = "C02TEST123"' \
                      '    "IOPlatformUUID" = "1234-ABCD-5678"' \
                      '    "board-id" = "Mac-ABCD"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.ioreg.system_serial_number a
    ext.tool.ioreg.baseboard_serial_number b
    ext.tool.ioreg.chassis_serial_number c
    ext.tool.ioreg.system_uuid d
    ext.tool.ioreg.baseboard_product_name e
    PATH=$_p
    assert_eq C02TEST123 "$a"
    assert_eq C02TEST123 "$b"
    assert_eq C02TEST123 "$c"
    assert_eq 1234-ABCD-5678 "$d"
    assert_eq Mac-ABCD "$e"
}

test_a_property_that_is_not_set_is_1_and_clears_outvar() {
    _stub_ioreg_lines '    "IOPlatformUUID" = "1234-ABCD-5678"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    _o=stale
    ext.tool.ioreg.system_serial_number _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_1_when_the_tool_is_missing() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; _o=stale
    ext.tool.ioreg.system_uuid _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_ioreg ioreg 'echo started > "$0.ran"; echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.ioreg.system_uuid v extra; _a=$?
    ext.tool.ioreg.system_serial_number 1bad; _b=$?
    __ext_tool_ioreg_dmi not_a_field v; _c=$?
    __ext_tool_ioreg_dmi system_uuid v extra extra2; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    [ ! -e "$TEST_DIR/bin/ioreg.ran" ] || fail "ioreg was started for a bad argument"
}

test_perf() {
    _stub_ioreg_lines '    "IOPlatformSerialNumber" = "C02TEST123"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    assert_perf 12000 30 'ext.tool.ioreg.system_serial_number t'
    PATH=$_p
}
