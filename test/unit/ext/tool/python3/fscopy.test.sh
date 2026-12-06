# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.fscopy

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_copies_the_bytes_and_the_permission_bits() {
    _have || return 0
    printf 'hello\000x' > "$TEST_DIR/a"; chmod 750 "$TEST_DIR/a"
    (umask 0; ext.tool.python3.fscopy "$TEST_DIR/a" "$TEST_DIR/b"); _rc=$?
    assert_eq 0 "$_rc"
    cmp -s "$TEST_DIR/a" "$TEST_DIR/b" || fail "bytes differ"
    assert_eq 750 "$(ls -l "$TEST_DIR/b" | cut -c2-10 | tr 'rwx-' '4210' | awk '{print substr($0,1,1)+substr($0,2,1)+substr($0,3,1) substr($0,4,1)+substr($0,5,1)+substr($0,6,1) substr($0,7,1)+substr($0,8,1)+substr($0,9,1)}')"
}

test_into_a_directory_and_over_an_existing_file() {
    _have || return 0
    printf new > "$TEST_DIR/a"; mkdir "$TEST_DIR/d"; printf old > "$TEST_DIR/b"
    ext.tool.python3.fscopy "$TEST_DIR/a" "$TEST_DIR/d"; ext.tool.python3.fscopy "$TEST_DIR/a" "$TEST_DIR/b"
    assert_eq new "$(cat "$TEST_DIR/d/a")"; assert_eq new "$(cat "$TEST_DIR/b")"
}

test_p_keeps_the_times() {
    _have || return 0
    printf x > "$TEST_DIR/a"; touch -t 200101020304 "$TEST_DIR/a"
    ext.tool.python3.fscopy -p "$TEST_DIR/a" "$TEST_DIR/b"; _rc=$?
    assert_eq 0 "$_rc"
    [ ! "$TEST_DIR/b" -nt "$TEST_DIR/a" ] && [ ! "$TEST_DIR/a" -nt "$TEST_DIR/b" ] || fail "times differ"
}

test_a_directory_source_and_dash_a_are_status_1() {
    _have || return 0
    mkdir "$TEST_DIR/d"; : > "$TEST_DIR/a"
    ext.tool.python3.fscopy "$TEST_DIR/d" "$TEST_DIR/x"; _a=$?
    ext.tool.python3.fscopy -a "$TEST_DIR/a" "$TEST_DIR/y"; _b=$?
    assert_eq 1 "$_a"; assert_eq 1 "$_b"
}

test_a_missing_source_and_the_same_file_are_status_3() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.python3.fscopy "$TEST_DIR/none" "$TEST_DIR/b"; _a=$?
    ext.tool.python3.fscopy "$TEST_DIR/a" "$TEST_DIR/a"; _b=$?
    assert_eq 3 "$_a"; assert_eq 3 "$_b"
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.fscopy a b; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.python3.fscopy a; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    printf x > "$TEST_DIR/p"
    assert_perf 60000 20 'ext.tool.python3.fscopy "$TEST_DIR/p" "$TEST_DIR/q"'
}
