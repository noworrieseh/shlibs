# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.which

setup() {
    mkdir b1 b2
    printf '#!/bin/sh\n' > b1/tool; chmod +x b1/tool
    printf '#!/bin/sh\n' > b2/tool; chmod +x b2/tool
    : > b1/notexec
    mkdir b1/adir
    OLDPATH=$PATH
    PATH=$TEST_DIR/b1:$TEST_DIR/b2:$PATH
}
teardown() { PATH=$OLDPATH; }

test_first_match() {
    assert_out "$TEST_DIR/b1/tool" "cmd.which tool"
}

test_all_matches() {
    run "cmd.which -a tool"
    assert_eq "$TEST_DIR/b1/tool
$TEST_DIR/b2/tool" "$OUTL"
}

test_output_variable() {
    cmd.which --var w tool
    assert_eq "$TEST_DIR/b1/tool" "$w"
}

test_agrees_with_command_v() {
    cmd.which --var w sh
    assert_eq "$(command -v sh)" "$w"
}

test_not_executable_or_directory_is_not_found() {
    assert_rc 1 "cmd.which notexec"
    assert_rc 1 "cmd.which adir"
    assert_rc 1 "cmd.which no-such-command-xyz"
}

test_name_with_slash() {
    assert_out "b1/tool" "cmd.which b1/tool"
    assert_rc 1 "cmd.which b1/notexec"
}

test_empty_path_entry_is_the_working_directory() {
    cd b1
    PATH=:/nonexistent
    cmd.which --var w tool
    PATH=$OLDPATH
    assert_eq "./tool" "$w"
}

test_silent_and_several_names() {
    run "cmd.which -s tool no-such-command-xyz"
    assert_eq 1 "$RC"
    assert_eq "" "$OUT"
}

test_options_and_optind() {
    OPTIND=5
    cmd.which -s tool
    assert_eq 5 "$OPTIND"
    assert_rc 2 "cmd.which"
    assert_rc 2 "cmd.which -x tool"
    assert_rc 2 "cmd.which --var 'bad name' tool"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 200 'cmd.which --var w tool'
}
