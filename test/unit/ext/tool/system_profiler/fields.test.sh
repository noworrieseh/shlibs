# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.system_profiler

# _stub_profiler_hw LINES...: an executable $TEST_DIR/bin/system_profiler that answers
# SPHardwareDataType with LINES and SPSoftwareDataType with an OS Loader Version.
_stub_profiler_hw() {
    mkdir -p "$TEST_DIR/bin"
    {
        printf '#!/bin/sh\ncase "$1" in\nSPHardwareDataType)\nprintf "%%s\\n"'
        for _line do printf " '%s'" "$_line"; done
        printf '\n;;\nSPSoftwareDataType)\nprintf "%%s\\n" "      OS Loader Version: 101.1"\n;;\nesac\n'
    } > "$TEST_DIR/bin/system_profiler"
    chmod +x "$TEST_DIR/bin/system_profiler"
}

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_semantic_fields_from_the_profiler() {
    _stub_profiler_hw \
        'Hardware:' \
        '    Model Name: MacBook Pro' \
        '    Model Identifier: Mac14,9' \
        '    Chip: Apple M2 Max' \
        '    Serial Number (system): C02TEST123' \
        '    Hardware UUID: 1234-ABCD-5678' \
        '    System Firmware Version: 11881.101.1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.system_profiler.bios_vendor a
    ext.tool.system_profiler.system_manufacturer b
    ext.tool.system_profiler.baseboard_manufacturer c
    ext.tool.system_profiler.chassis_manufacturer d
    ext.tool.system_profiler.bios_version e
    ext.tool.system_profiler.bios_revision f
    ext.tool.system_profiler.firmware_revision g
    ext.tool.system_profiler.system_product_name h
    ext.tool.system_profiler.system_version i
    ext.tool.system_profiler.system_serial_number j
    ext.tool.system_profiler.baseboard_serial_number k
    ext.tool.system_profiler.chassis_serial_number l
    ext.tool.system_profiler.system_uuid m
    ext.tool.system_profiler.chassis_type n
    ext.tool.system_profiler.processor_version o
    PATH=$_p
    assert_eq 'Apple Inc.' "$a"
    assert_eq 'Apple Inc.' "$b"
    assert_eq 'Apple Inc.' "$c"
    assert_eq 'Apple Inc.' "$d"
    assert_eq 11881.101.1 "$e"
    assert_eq 11881.101.1 "$f"
    assert_eq 101.1 "$g"
    assert_eq 'MacBook Pro' "$h"
    assert_eq Mac14,9 "$i"
    assert_eq C02TEST123 "$j"
    assert_eq C02TEST123 "$k"
    assert_eq C02TEST123 "$l"
    assert_eq 1234-ABCD-5678 "$m"
    assert_eq Notebook "$n"
    assert_eq 'Apple M2 Max' "$o"
}

test_what_is_not_exposed_is_1_not_data() {
    # No Processor Speed in the output: the answer is "cannot say", not the string "unavailable".
    _stub_profiler_hw '    Model Name: MacBook Pro'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    _o=stale
    ext.tool.system_profiler.processor_frequency _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_fallback_labels_for_processor_fields() {
    _stub_profiler_hw \
        '    Model Name: Mac mini' \
        '    Processor Name: Intel Core i7' \
        '    Processor Speed: 2.50 GHz'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.system_profiler.processor_version a
    ext.tool.system_profiler.processor_frequency b
    ext.tool.system_profiler.chassis_type c
    PATH=$_p
    assert_eq 'Intel Core i7' "$a"
    assert_eq '2.50 GHz' "$b"
    assert_eq Desktop "$c"
}

test_status_1_when_the_tool_is_missing() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; _o=stale
    ext.tool.system_profiler.system_manufacturer _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool system_profiler 'echo started > "$0.ran"; echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.system_profiler.system_uuid v extra; _a=$?
    ext.tool.system_profiler.bios_version 1bad; _b=$?
    __ext_tool_system_profiler_dmi not_a_field v; _c=$?
    __ext_tool_system_profiler_dmi system_uuid v extra extra2; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    [ ! -e "$TEST_DIR/bin/system_profiler.ran" ] || fail "system_profiler was started for a bad argument"
}

test_perf() {
    _stub_profiler_hw '    Serial Number (system): C02TEST123'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    assert_perf 12000 30 'ext.tool.system_profiler.system_serial_number t'
    PATH=$_p
}
