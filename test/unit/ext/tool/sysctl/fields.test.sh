# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sysctl

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

_stub_keys() {
    _stub_tool sysctl 'case "$2" in
        hw.model) printf "Mac14,9" ;;
        machdep.cpu.brand_string) printf "Apple M2 Max" ;;
        machdep.cpu.vendor) printf "Apple" ;;
        hw.cpufrequency) printf "3200000000" ;;
        *) exit 1 ;;
    esac'
}

test_semantic_fields_reach_the_right_keys() {
    _stub_keys
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.sysctl.system_version a
    ext.tool.sysctl.system_family b
    ext.tool.sysctl.baseboard_product_name c
    ext.tool.sysctl.chassis_type d
    ext.tool.sysctl.chassis_version e
    ext.tool.sysctl.processor_family f
    ext.tool.sysctl.processor_manufacturer g
    ext.tool.sysctl.processor_version h
    ext.tool.sysctl.processor_frequency i
    PATH=$_p
    assert_eq Mac14,9 "$a"
    assert_eq Mac14,9 "$b"
    assert_eq Mac14,9 "$c"
    assert_eq Mac14,9 "$d"
    assert_eq Mac14,9 "$e"
    assert_eq 'Apple M2 Max' "$f"
    assert_eq Apple "$g"
    assert_eq 'Apple M2 Max' "$h"
    assert_eq '3.20 GHz' "$i"
}

test_fallback_keys() {
    _stub_tool sysctl 'case "$2" in
        machdep.cpu.brand_string|machdep.cpu.vendor) exit 1 ;;
        hw.machine) printf "arm64" ;;
        hw.cputype) printf "16777228" ;;
        *) exit 1 ;;
    esac'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.sysctl.processor_family a
    ext.tool.sysctl.processor_manufacturer b
    PATH=$_p
    assert_eq arm64 "$a"; assert_eq Apple "$b"
}

test_a_fact_sysctl_cannot_give_is_1_and_clears_outvar() {
    _stub_tool sysctl 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    _o=stale
    ext.tool.sysctl.processor_version _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_a_non_numeric_frequency_is_1_and_clears_outvar() {
    _stub_tool sysctl 'printf "N/A"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    _o=stale
    ext.tool.sysctl.processor_frequency _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_1_when_the_tool_is_missing() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; _o=stale
    ext.tool.sysctl.system_version _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool sysctl 'echo started > "$0.ran"; echo Mac14,9'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.sysctl.system_version v extra; _a=$?
    ext.tool.sysctl.chassis_type 1bad; _b=$?
    __ext_tool_sysctl_dmi not_a_field v; _c=$?
    __ext_tool_sysctl_dmi system_version v extra extra2; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    [ ! -e "$TEST_DIR/bin/sysctl.ran" ] || fail "sysctl was started for a bad argument"
}

test_perf() {
    _stub_keys
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    assert_perf 12000 30 'ext.tool.sysctl.system_version t'
    PATH=$_p
}
