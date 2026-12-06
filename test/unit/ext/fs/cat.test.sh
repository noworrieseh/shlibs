# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.cat

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_writes_the_files_in_order() {
    printf 'a\n' > "$TEST_DIR/1"; printf 'b\n' > "$TEST_DIR/2"
    _o=$(ext.fs.cat "$TEST_DIR/1" "$TEST_DIR/2")
    assert_eq 'a
b' "$_o"
}

test_a_name_that_starts_with_a_hyphen_is_a_file() {
    mkdir -p "$TEST_DIR/w"; printf hyphen > "$TEST_DIR/w/-n"
    _o=$(cd "$TEST_DIR/w" && ext.fs.cat -n)
    assert_eq hyphen "$_o"
}

test_a_missing_file_is_status_1() {
    ext.fs.cat "$TEST_DIR/none" 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_2_and_no_process_for_no_argument() {
    _stub_tool cat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.cat; _a=$?
    PATH=$_p
    assert_eq 2 "$_a"
    ! _ran cat || fail "cat was started for a bad argument"
}

test_x_replaces_the_subshell_and_reads_stdin() {
    printf 'x1' > "$TEST_DIR/in"
    ( ext.fs.cat -x - ) <"$TEST_DIR/in" >"$TEST_DIR/out"
    assert_eq x1 "$(cat "$TEST_DIR/out")"
}

test_x_without_a_file_is_status_2() {
    ext.fs.cat -x; _rc=$?
    assert_eq 2 "$_rc"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf x > "$TEST_DIR/f"
    assert_perf 12000 30 'ext.fs.cat "$TEST_DIR/f" >/dev/null'
}
