# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.sys.cpus

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_a_positive_number() {
    ext.sys.cpus v; _rc=$?
    assert_eq 0 "$_rc"
    assert_match "$v" '^[0-9]+$'
    [ "$v" -ge 1 ] || fail "expected at least 1 cpu, got $v"
}

test_printed_when_there_is_no_outvar() {
    ext.sys.cpus v
    assert_eq "$v" "$(ext.sys.cpus)"
}

test_status_2_for_bad_arguments_and_no_process() {
    for _t in getconf nproc sysctl; do _stub_tool "$_t" 'echo started > "$0.ran"; echo 4'; done
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.cpus 1bad; _a=$?
    ext.sys.cpus a b; _b=$?
    PATH=$_p
    assert_eq 22 "$_a$_b"
    for _t in getconf nproc sysctl; do
        [ ! -e "$TEST_DIR/bin/$_t.ran" ] || fail "$_t was started for a bad argument"
    done
}

test_getconf_is_first_and_a_failing_tool_hands_over() {
    _stub_tool getconf 'echo 7'
    _stub_tool nproc 'echo 3'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.cpus v
    assert_eq 7 "$v"
    _stub_tool getconf 'echo "getconf: no such parameter" >&2; exit 64'
    ext.sys.cpus v
    assert_eq 3 "$v"
    _stub_tool nproc 'echo 0'
    _stub_tool sysctl 'echo 5'
    ext.sys.cpus v
    PATH=$_p
    assert_eq 5 "$v"
}

test_status_3_when_no_tool_gives_a_positive_number_and_outvar_cleared() {
    for _t in getconf nproc sysctl; do _stub_tool "$_t" 'exit 1'; done
    _stub_tool python3 'exit 1'
    [ ! -r /proc/cpuinfo ] || return 0    # procfs answers where /proc exists
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    v=old
    ext.sys.cpus v; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"
    assert_eq '' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.sys.cpus t'
}
