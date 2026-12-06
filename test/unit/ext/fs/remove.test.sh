# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.remove

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_removes_files_and_a_missing_one_is_fine() {
    : > "$TEST_DIR/a"; : > "$TEST_DIR/b"
    ext.fs.remove "$TEST_DIR/a" "$TEST_DIR/b" "$TEST_DIR/none"; _rc=$?
    assert_eq 0 "$_rc"
    [ ! -e "$TEST_DIR/a" ] && [ ! -e "$TEST_DIR/b" ] || fail "files remain"
}

test_a_name_that_starts_with_a_hyphen_is_a_path() {
    mkdir -p "$TEST_DIR/w"
    : > "$TEST_DIR/w/-f"
    (cd "$TEST_DIR/w" && ext.fs.remove -f)
    # "-f" alone is not an option here: it is the path
    [ ! -e "$TEST_DIR/w/-f" ] || fail "-f was taken as an option"
}

test_r_removes_a_tree() {
    mkdir -p "$TEST_DIR/t/u"; : > "$TEST_DIR/t/u/f"
    ext.fs.remove -r "$TEST_DIR/t"; _rc=$?
    assert_eq 0 "$_rc"
    [ ! -e "$TEST_DIR/t" ] || fail "tree remains"
}

test_a_directory_without_r_is_status_1() {
    mkdir -p "$TEST_DIR/d"
    ext.fs.remove "$TEST_DIR/d" 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
    [ -d "$TEST_DIR/d" ] || fail "directory removed without -r"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool rm 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.remove; _a=$?
    ext.fs.remove -r; _b=$?
    PATH=$_p
    assert_eq 22 "$_a$_b"
    ! _ran rm || fail "rm was started for a bad argument"
}

test_the_setting_chooses_the_tool_order() {
    : > "$TEST_DIR/f"
    _stub_tool rm 'exit 1'
    _stub_tool perl 'exit 0'
    rm -f "$TEST_DIR/bin/rm.ran" "$TEST_DIR/bin/perl.ran"
    local SHLIBS_CFG_ext_fs_remove='perl rm'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.fs.remove "$TEST_DIR/f"; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    _ran perl || fail 'perl was not tried'
    ! _ran rm || fail 'rm was tried before perl'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > "$TEST_DIR/p"
    assert_perf 12000 30 'ext.fs.remove "$TEST_DIR/p"'
}
