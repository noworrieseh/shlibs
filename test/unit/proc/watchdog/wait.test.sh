# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.watchdog

# no sleep before a check: wait returns when the watchdog has finished, and it creates the flag first
test_fired() {
    sleep 30 & p=$!
    t_track "$p"
    proc.watchdog.start "$p" 0.2 flag w
    proc.watchdog.wait "$w"; assert_eq 0 $? "fired"
    assert_ok '[ -e flag ]'
    wait "$p" 2>/dev/null; rc=$?
    [ "$rc" -gt 128 ] || fail "the PID was not killed (status $rc)"
}

test_stopped() {
    sleep 30 & p=$!
    t_track "$p"
    proc.watchdog.start "$p" 30 flag w
    proc.watchdog.stop "$w"
    proc.watchdog.wait "$w"; assert_eq 1 $? "stopped: did not fire"
    assert_rc 1 '[ -e flag ]'
    assert_ok "kill -0 $p" "the PID is alive"
    kill "$p"; wait "$p" 2>/dev/null
}

# a watchdog started in a subshell is not this shell's child: wait cannot wait for it
test_not_a_child() {
    sleep 30 & p=$!
    t_track "$p"
    w=$(proc.watchdog.start "$p" 30 flag w; printf '%s' "$w")
    t_track "${w%% *}"
    proc.watchdog.wait "$w"; assert_eq 2 $?
    proc.watchdog.stop "$w"
    kill "$p"; wait "$p" 2>/dev/null
}

test_bad() {
    assert_rc 2 'proc.watchdog.wait x'
    assert_rc 2 'proc.watchdog.wait "123 flag"'      # not the FLAGFILE.sleep of a handle
    assert_rc 2 'proc.watchdog.wait ""'
}

# A watchdog that has already been waited for (stopped): its result at once.  45 to 65 us in bash, zsh
# and dash; about 1.2 ms in ksh93, whose wait for a process it has already reaped is slow (measured).
test_perf() {
    sleep 30 & p=$!
    t_track "$p"
    proc.watchdog.start "$p" 30 flag w
    proc.watchdog.stop "$w"
    case $TEST_SHELL in ksh) _budget=5000 ;; *) _budget=300 ;; esac
    assert_perf "$_budget" 50 'proc.watchdog.wait "$w"' 'a watchdog already done'
    kill "$p"; wait "$p" 2>/dev/null
}
