# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.touch

test_creates_missing_files() {
    cmd.touch a 'b c'
    assert_file a
    assert_file 'b c'
    assert_eq 0 "$(wc -c < a | tr -d ' ')"
}

test_no_create() {
    cmd.touch -c nosuch
    assert_eq 0 $?
    assert_fails "[ -e nosuch ]"
}

test_existing_file_is_not_possible_in_shell_code() {
    printf 'keep' > f
    run "cmd.touch f"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "not supported"
    assert_eq keep "$(cat f)"
}

test_failures() {
    run "cmd.touch /nonexistent/dir/f ok"
    assert_eq 1 "$RC"
    assert_file ok
    assert_rc 2 "cmd.touch"
    assert_rc 2 "cmd.touch -m f 2>/dev/null"
}

# ---- performance ------------------------------------------------------------

# creating a file runs no process.  A counter rather than $RANDOM: dash has no RANDOM, and the same
# name on every call would turn the later calls into "already exists" (status 2).
test_perf() {
    __t_touch_i=0
    assert_perf 1000 200 'cmd.touch "new$__t_touch_i"; __t_touch_i=$((__t_touch_i + 1))'
}
