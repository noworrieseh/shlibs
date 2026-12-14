# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.proc.state
# import: ext.proc.comm
# import: io.fd.open
# import: io.fd.close
# import: ext.fs.mkfifo
# import: proc.until
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_this_shell_is_running_or_sleeping() {
    ext.proc.state "$$" v; _rc=$?
    assert_eq 0 "$_rc"
    case $v in [RSU]) ;; *) fail "state $v" ;; esac
    # a command substitution makes this shell wait for it, so the second read says S where the direct one said R:
    # each is checked, not compared
    _v2=$(ext.proc.state "$$"); case $_v2 in [RSU]) ;; *) fail "state $_v2 in a command substitution" ;; esac
}

# A zombie: a process whose parent does not wait for it.  The parent forks a child that waits for a line on a FIFO, writes
# the child's id, then execs sleep, which never waits.  The line is sent once the parent is sleep (a sh that had not exec'd
# yet would wait for the child itself), so the child ends as a child of sleep.  Neither the exec nor the child becoming a
# zombie is an event this shell can wait for (neither is its child): both are polled, the bound only limits how long a
# failure takes.
test_a_zombie_is_Z() {
    ext.fs.mkfifo "$TEST_DIR/id" "$TEST_DIR/go"
    io.fd.open _id rw "$TEST_DIR/id"
    io.fd.open _go rw "$TEST_DIR/go"
    sh -c '( read -r _ <"$2" ) & printf "%s\n" "$!" >"$1"; exec sleep 30' zombie-parent "$TEST_DIR/id" "$TEST_DIR/go" &
    _parent=$!
    t_track "$_parent"
    IFS= read -r _z <&"$_id"
    proc.until _comm_is "$_parent" sleep || fail "the parent did not exec sleep"
    printf '\n' >&"$_go"
    proc.until _state_is "$_z" Z || fail "no zombie: state $(ext.proc.state "$_z")"
    kill -0 "$_z" 2>/dev/null || fail "kill -0 should succeed for a zombie"
    kill "$_parent" 2>/dev/null; wait "$_parent" 2>/dev/null
    io.fd.close "$_id"; io.fd.close "$_go"
}

test_the_order_comes_from_the_setting() {
    local SHLIBS_CFG_ext_proc_state=ps
    _stub_tool ps 'echo " T+"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.proc.state 1 v
    PATH=$_p
    assert_eq T "$v"
}

test_a_process_that_is_not_there_is_status_1_and_outvar_cleared() {
    v=old
    ext.proc.state 99999999 v; _rc=$?
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_2_and_no_process_for_bad_arguments() {
    local SHLIBS_CFG_ext_proc_state=ps
    _stub_tool ps 'echo S'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.proc.state; _a=$?
    ext.proc.state 1x; _b=$?
    ext.proc.state 1 1bad; _c=$?
    ext.proc.state 1 v extra; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    ! _ran ps || fail "ps was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 15000 30 'ext.proc.state "$$" t'
}
