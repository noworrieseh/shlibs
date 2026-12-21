# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.touch

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_creates_a_missing_file_and_keeps_an_existing_one() {
    _have || return 0
    printf keep > "$TEST_DIR/a"
    ext.tool.python3.touch "$TEST_DIR/a" "$TEST_DIR/b"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq keep "$(cat "$TEST_DIR/a")"; [ -f "$TEST_DIR/b" ] || fail "not created"
}

test_an_existing_file_gets_the_current_time() {
    _have || return 0
    : > "$TEST_DIR/a"; touch -t 200001010000 "$TEST_DIR/a"
    ext.tool.python3.touch "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    _m=$(python3 -c 'import os,sys;print(int(os.stat(sys.argv[1]).st_mtime))' "$TEST_DIR/a")
    [ "$_m" -gt 946684800 ] || fail "mtime not updated"
}

test_a_file_in_a_missing_directory_is_status_3() {
    _have || return 0
    ext.tool.python3.touch "$TEST_DIR/none/a"; _rc=$?
    assert_eq 3 "$_rc"
}

# There is no -t (ext.fs.settimes sets a time): a name that looks like an option is a file, as for `touch --`.
test_a_name_that_looks_like_an_option_is_a_file() {
    _have || return 0
    (cd "$TEST_DIR" && ext.tool.python3.touch -t); _rc=$?
    assert_eq 0 "$_rc"
    [ -f "$TEST_DIR/-t" ] || fail "-t was not made as a file"
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.touch a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_file() {
    ext.tool.python3.touch; _a=$?
    assert_eq 2 "$_a"
}

test_perf() {
    _have || return 0
    : > "$TEST_DIR/p"
    assert_perf 60000 20 'ext.tool.python3.touch "$TEST_DIR/p"'
}
