# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.find

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_lists_the_paths_below_a_directory() {
    mkdir -p "$TEST_DIR/t/sub"; : > "$TEST_DIR/t/a"; : > "$TEST_DIR/t/b.txt"; : > "$TEST_DIR/t/sub/c.txt"
    ext.tool.find.paths "$TEST_DIR/t" '' '' '' > "$TEST_DIR/all"
    assert_contains "$(cat "$TEST_DIR/all")" "$TEST_DIR/t/a"
    assert_contains "$(cat "$TEST_DIR/all")" "$TEST_DIR/t/sub/c.txt"

    ext.tool.find.paths "$TEST_DIR/t" f '' '' > "$TEST_DIR/files"
    assert_eq "$(printf '%s\n%s\n%s\n' "$TEST_DIR/t/a" "$TEST_DIR/t/b.txt" "$TEST_DIR/t/sub/c.txt" | sort)" \
              "$(sort "$TEST_DIR/files")"
}

test_type_and_name_are_questions_not_find_expressions() {
    mkdir -p "$TEST_DIR/t/sub"; : > "$TEST_DIR/t/a.txt"; : > "$TEST_DIR/t/b.md"; ln -s a.txt "$TEST_DIR/t/l"
    ext.tool.find.paths "$TEST_DIR/t" d '' '' > "$TEST_DIR/dirs"
    assert_eq "$TEST_DIR/t/sub" "$(cat "$TEST_DIR/dirs")"
    ext.tool.find.paths "$TEST_DIR/t" f '*.txt' '' > "$TEST_DIR/named"
    assert_eq "$TEST_DIR/t/a.txt" "$(cat "$TEST_DIR/named")"
    ext.tool.find.paths "$TEST_DIR/t" l '' '' > "$TEST_DIR/links"
    assert_eq "$TEST_DIR/t/l" "$(cat "$TEST_DIR/links")"
}

test_null_separated_output() {
    mkdir -p "$TEST_DIR/t"; : > "$TEST_DIR/t/a"
    ext.tool.find.paths "$TEST_DIR/t" f '' -0 > "$TEST_DIR/nul"
    assert_eq "$TEST_DIR/t/a" "$(tr '\000' '\n' < "$TEST_DIR/nul")"
}

test_a_missing_directory_is_3_and_no_find_is_1() {
    ext.tool.find.paths "$TEST_DIR/none" '' '' '' 2>/dev/null; _a=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.find.paths . '' '' '' >/dev/null; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool find 'echo started > "$0.ran"; echo x'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.find.paths; _a=$?
    ext.tool.find.paths . f; _b=$?
    ext.tool.find.paths . x '' ''; _c=$?
    ext.tool.find.paths . f '' -z; _d=$?
    ext.tool.find.paths . f '' '' extra; _e=$?
    PATH=$_p
    assert_eq 22222 "$_a$_b$_c$_d$_e"
    [ ! -e "$TEST_DIR/bin/find.ran" ] || fail "find was started for a bad argument"
}

test_perf() {
    mkdir -p "$TEST_DIR/t"
    assert_perf 12000 30 'ext.tool.find.paths "$TEST_DIR/t" f "" "" >/dev/null'
}
