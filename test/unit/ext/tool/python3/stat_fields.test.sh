# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

_have() { command -v python3 >/dev/null 2>&1; }

test_each_field_of_a_file() {
    _have || return 0
    printf 12345 > "$TEST_DIR/a"; chmod 4751 "$TEST_DIR/a" 2>/dev/null || chmod 751 "$TEST_DIR/a"
    touch -t 200101020304 "$TEST_DIR/a"
    ext.tool.python3.size "$TEST_DIR/a" _o; assert_eq 5 "$_o"
    ext.tool.python3.nlink "$TEST_DIR/a" _o; assert_eq 1 "$_o"
    __ext_tool_python3_stat_field owner_id "$TEST_DIR/a" _o; assert_eq "$(id -u)" "$_o"
    ext.tool.python3.gid "$TEST_DIR/a" _o; case $_o in [0-9]*) ;; *) fail "gid: $_o" ;; esac
    for _f in mtime atime ctime; do
        case $_f in
            mtime) ext.tool.python3.mtime "$TEST_DIR/a" _o ;;
            atime) ext.tool.python3.atime "$TEST_DIR/a" _o ;;
            ctime) ext.tool.python3.ctime "$TEST_DIR/a" _o ;;
        esac
        case $_o in [0-9]*) ;; *) fail "$_f: $_o" ;; esac
    done
    ext.tool.python3.mode "$TEST_DIR/a" _o; case $_o in 4751|751) ;; *) fail "mode: $_o" ;; esac
}

test_a_symlink_is_described_itself() {
    _have || return 0
    ln -s 0123456789 "$TEST_DIR/l"
    ext.tool.python3.size "$TEST_DIR/l" _o
    assert_eq 10 "$_o"
}

test_no_such_file_is_status_3_and_clears_outvar() {
    _have || return 0
    _o=stale
    ext.tool.python3.size "$TEST_DIR/none" _o; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_the_public_owner_id_field_alias() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.python3.owner_id "$TEST_DIR/a" _o
    assert_eq "$(id -u)" "$_o"
}

test_status_1_when_missing_or_silent_and_outvar_cleared() {
    mkdir -p "$TEST_DIR/empty"
    _stub_tool python3 'exit 1'
    _p=$PATH; _o=stale
    PATH=$TEST_DIR/empty; ext.tool.python3.size "$TEST_DIR/a" _o; _a=$?
    PATH=$TEST_DIR/bin; _o=stale; ext.tool.python3.mode "$TEST_DIR/a" _o; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$_o"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool python3 'echo started > "$0.ran"; echo 5'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.size "$TEST_DIR/a" _o extra; _a=$?
    __ext_tool_python3_stat_field colour "$TEST_DIR/a" _o; _b=$?
    ext.tool.python3.mode "$TEST_DIR/a" 1bad; _c=$?
    __ext_tool_python3_stat_field size "$TEST_DIR/a" _o extra extra2; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    [ ! -e "$TEST_DIR/bin/python3.ran" ] || fail "python3 was started for a bad argument"
}

test_perf() {
    _have || return 0
    : > "$TEST_DIR/p"
    assert_perf 60000 20 'ext.tool.python3.size "$TEST_DIR/p" _o'
}
