# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.start
# import: proc.wait
# import: proc.latch
# import: io.fd.open
# import: io.fd.close
# import: ext.proc.comm
# import: str.isdigit
# import: proc.until
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

# /bin/sleep by its path: ksh93 has a sleep builtin, which runs in the subshell like a function.  The handle is the
# subshell's id until the subshell execs sleep, which this shell cannot wait for (polled; the bound only limits how long a
# failure takes); once it has, a TERM to the handle ends sleep itself, and nothing is left running.
test_an_external_command_is_exec_d_so_the_handle_is_its_own_id() {
    proc.start h /bin/sleep 30; _rc=$?
    t_track "$h"
    assert_eq 0 "$_rc"
    proc.until _comm_is "$h" sleep ||
        fail "the process is $(ext.proc.comm "$h"), not sleep"
    kill "$h"; proc.wait "$h" _st
    assert_eq 143 "$_st"
}

test_a_function_runs_with_its_arguments_and_gives_its_status() {
    _f() { printf '%s|' "$@" >"$TEST_DIR/out"; return 7; }
    proc.start h _f a 'b c' ''
    proc.wait "$h" st
    assert_eq 7 "$st"
    assert_eq 'a|b c||' "$(cat "$TEST_DIR/out")"
}

test_a_public_dotted_name_is_called_as_its_function() {
    proc.start h str.isdigit 123; proc.wait "$h" a
    proc.start h str.isdigit abc; proc.wait "$h" b
    assert_eq 01 "$a$b"
}

test_its_output_is_where_the_call_sends_it() {
    proc.start h printf 'to the file\n' >"$TEST_DIR/out"
    proc.wait "$h" _st
    assert_eq 'to the file' "$(cat "$TEST_DIR/out")"
}

test_it_reads_dev_null_whatever_the_call_reads() {
    printf 'data\n' >"$TEST_DIR/in"
    proc.start h cat <"$TEST_DIR/in" >"$TEST_DIR/out"
    proc.wait "$h" _st
    assert_eq '' "$(cat "$TEST_DIR/out")"
}

test_no_descriptor_above_2_reaches_it() {
    : >"$TEST_DIR/f"
    io.fd.open fd w "$TEST_DIR/f"
    proc.start h sh -c 'if [ -e "/dev/fd/$1" ]; then echo open; else echo closed; fi' x "$fd" >"$TEST_DIR/out"
    proc.wait "$h" _st
    io.fd.close "$fd"
    assert_eq closed "$(cat "$TEST_DIR/out")"
}

test_a_function_that_exits_runs_no_zshexit_hooks() {
    skip_on "bash bash3 sh ksh" "zshexit hooks are zsh's" && return 0
    eval '_hook() { : >"$TEST_DIR/hook-ran"; }; zshexit_functions+=(_hook)'
    _g() { exit 3; }
    proc.start h _g
    proc.wait "$h" st
    eval 'zshexit_functions=(${zshexit_functions:#_hook})'
    assert_eq 3 "$st"
    [ ! -e "$TEST_DIR/hook-ran" ] || fail "the script's zshexit hook ran in the background process"
}

test_status_2_and_nothing_started_for_bad_arguments() {
    proc.start; _a=$?
    proc.start h; _b=$?
    proc.start 1bad true; _c=$?
    proc.start h -x; _d=$?
    proc.start h no_such_command_shlibs_xyz; _e=$?
    proc.start h ''; _f=$?
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # a start and its wait: one fork for the subshell, the exec of true
    assert_perf 25000 20 'proc.start h true; proc.wait "$h" s'
}
