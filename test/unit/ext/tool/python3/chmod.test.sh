# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.chmod

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_sets_exactly_the_mode_on_every_file() {
    _have || return 0
    : > "$TEST_DIR/a"; : > "$TEST_DIR/b"
    ext.tool.python3.chmod 640 "$TEST_DIR/a" "$TEST_DIR/b"; _rc=$?
    assert_eq 0 "$_rc"
    case $(ls -l "$TEST_DIR/a") in -rw-r-----*) ;; *) fail "mode a" ;; esac
    case $(ls -l "$TEST_DIR/b") in -rw-r-----*) ;; *) fail "mode b" ;; esac
}

test_a_missing_file_is_status_3_and_the_others_are_changed() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.python3.chmod 600 "$TEST_DIR/none" "$TEST_DIR/a"; _rc=$?
    assert_eq 3 "$_rc"
    case $(ls -l "$TEST_DIR/a") in -rw-------*) ;; *) fail "mode a" ;; esac
}

test_a_symbolic_mode_is_status_1() {
    _have || return 0
    : > "$TEST_DIR/a"
    for _m in u+x a=r 99999 8 ''; do
        ext.tool.python3.chmod "$_m" "$TEST_DIR/a"; _rc=$?
        assert_eq 1 "$_rc"
    done
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.chmod 600 a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_a_missing_file() {
    ext.tool.python3.chmod 600; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    : > "$TEST_DIR/p"
    assert_perf 60000 20 'ext.tool.python3.chmod 644 "$TEST_DIR/p"'
}
