# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.bsdstat
# import: ext.fs.settimes

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_twenty_words() {
    ext.tool.bsdstat.avail || return 0
    printf 12345 > "$TEST_DIR/f"; chmod 640 "$TEST_DIR/f"
    ext.tool.bsdstat.file_info "$TEST_DIR/f" v; _rc=$?
    assert_eq 0 "$_rc"
    eval "set -- $v"
    assert_eq 20 "$#"
    assert_eq file "$1"; assert_eq 0640 "$2"; assert_eq 5 "$3"
}

test_L_follows_a_link() {
    ext.tool.bsdstat.avail || return 0
    : > "$TEST_DIR/t"; ln -s t "$TEST_DIR/l"
    ext.tool.bsdstat.file_info "$TEST_DIR/l" a; ext.tool.bsdstat.file_info -L "$TEST_DIR/l" b
    eval "set -- $a"; assert_eq link "$1"
    eval "set -- $b"; assert_eq file "$1"
}

# BSD stat -L falls back to the link itself when the target is missing; GNU stat and python3 fail, so this is 3.
test_L_on_a_dangling_link_is_3() {
    ext.tool.bsdstat.avail || return 0
    ln -s nowhere "$TEST_DIR/d"
    v=old; ext.tool.bsdstat.file_info -L "$TEST_DIR/d" v; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$v"
    ext.tool.bsdstat.file_info "$TEST_DIR/d" v; _rc=$?
    assert_eq 0 "$_rc"; eval "set -- $v"; assert_eq link "$1"
}

test_no_such_file_is_3_and_missing_or_wrong_flavour_is_1() {
    ext.tool.bsdstat.avail || return 0
    v=old
    ext.tool.bsdstat.file_info "$TEST_DIR/none" v; _a=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    v=old; ext.tool.bsdstat.file_info x v; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool stat 'echo started > "$0.ran"; echo 1'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.bsdstat.file_info x v extra; _a=$?
    ext.tool.bsdstat.file_info -L x 1bad; _b=$?
    __ext_tool_bsdstat_file_info x v extra extra2; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    [ ! -e "$TEST_DIR/bin/stat.ran" ] || fail "stat was started for a bad argument"
}

test_nanoseconds_and_times_before_1970() {
    ext.tool.bsdstat.avail || return 0
    : > "$TEST_DIR/n"
    ext.fs.settimes 1600000000.25 1600000100.5 "$TEST_DIR/n" || return 0    # no tool here sets a fraction
    ext.tool.bsdstat.file_info "$TEST_DIR/n" v
    eval "set -- $v"
    assert_eq 1600000000 "$4"; assert_eq 1600000100 "$5"
    assert_eq 250000000 "${17}"; assert_eq 500000000 "${18}"
    ext.fs.settimes -86400.5 -1.25 "$TEST_DIR/n" || return 0               # needs python3
    ext.tool.bsdstat.file_info "$TEST_DIR/n" v
    eval "set -- $v"
    assert_eq -86401 "$4"; assert_eq -2 "$5"
    assert_eq 500000000 "${17}"; assert_eq 750000000 "${18}"
}

test_perf() {
    ext.tool.bsdstat.avail || return 0
    : > "$TEST_DIR/p"
    assert_perf 12000 30 'ext.tool.bsdstat.file_info "$TEST_DIR/p" v'
}
