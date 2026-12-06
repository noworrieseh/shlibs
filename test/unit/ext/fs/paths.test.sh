# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_lists_the_paths_below_a_directory() {
    mkdir -p "$TEST_DIR/t/s"; : > "$TEST_DIR/t/a"; : > "$TEST_DIR/t/s/b"
    _o=$(ext.fs.paths -t f "$TEST_DIR/t" | sort | tr '\n' ' ')
    assert_eq "$TEST_DIR/t/a $TEST_DIR/t/s/b " "$_o"
}

test_type_and_name_filter_the_paths() {
    mkdir -p "$TEST_DIR/t/s"; : > "$TEST_DIR/t/a"; : > "$TEST_DIR/t/s/b.txt"; : > "$TEST_DIR/t/s/c"
    _o=$(ext.fs.paths -t f -n '*.txt' "$TEST_DIR/t" | sort | tr '\n' ' ')
    assert_eq "$TEST_DIR/t/s/b.txt " "$_o"
    _o=$(ext.fs.paths -t d "$TEST_DIR/t" | sort | tr '\n' ' ')
    assert_eq "$TEST_DIR/t/s " "$_o"
}

test_print0_keeps_names_whole() {
    mkdir -p "$TEST_DIR/t"; : > "$TEST_DIR/t/a b"
    _n=$(ext.fs.paths -t f -0 "$TEST_DIR/t" | tr '\0' '\n' | wc -l | tr -d ' ')
    assert_eq 1 "$_n"
}

test_a_missing_directory_is_status_1() {
    ext.fs.paths "$TEST_DIR/none" 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_2_for_bad_arguments_and_a_bad_setting_with_no_process() {
    _stub_tool find 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.paths; _a=$?
    ext.fs.paths -t x "$TEST_DIR"; _b=$?
    ext.fs.paths -x "$TEST_DIR"; _c=$?
    ext.fs.paths "$TEST_DIR" extra; _d=$?
    local SHLIBS_CFG_ext_fs_paths='bad tool'
    ext.fs.paths "$TEST_DIR"; _e=$?
    PATH=$_p
    assert_eq 22222 "$_a$_b$_c$_d$_e"
    ! _ran find || fail "find was started for a bad argument or setting"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    mkdir -p "$TEST_DIR/t"
    assert_perf 12000 30 'ext.fs.paths -t f "$TEST_DIR/t" >/dev/null'
}
