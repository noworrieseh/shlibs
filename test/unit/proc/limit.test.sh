# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.limit
# import: str.isdigit
# import: proc.until
. "$TEST_ROOT/test/unit/proc/_helpers.sh"

test_a_slow_command_is_killed_and_the_rest_give_their_status() {
    proc.limit 0.2 sleep 3; _a=$?
    proc.limit 2 true; _b=$?
    proc.limit 2 false; _c=$?
    proc.limit 0 true; _d=$?
    proc.limit 0.000 true; _e=$?
    assert_eq '124 0 1 124 124' "$_a $_b $_c $_d $_e"
}

test_a_function_and_a_public_dotted_name() {
    _f() { return 5; }
    proc.limit 2 _f; _a=$?
    proc.limit 2 str.isdigit 12; _b=$?
    assert_eq '5 0' "$_a $_b"
}

# the process killed is the one that runs: a function that execs its program is stopped with it.  The sleep's argument is
# this run's own (7.PID): ps lists the whole host, and a fixed one also counted the sleep of this file running in another
# shell at the same time.  proc.limit has waited for the program (its own background job), so once it returns the program
# is gone: no waiting here.
_lim_exec() { exec sleep "7.$$"; }
test_an_execing_function_is_stopped_with_its_program() {
    proc.limit 0.2 _lim_exec; assert_eq 124 $?
    _n=$(ps -ax -o command= | grep -cxF "sleep 7.$$")
    assert_eq 0 "$_n" "the program outlived its time limit"
}

# a quick command leaves no watchdog sleep running (a TERM before the old watchdog's trap left one).  The time limit is this
# run's own, 5.000 to 9.999 s from the PID, for the same reason.  The sleep is the watchdog's child, not this shell's:
# proc.watchdog.stop kills it, but no shell can wait for another's process to finish ending, so the check waits (up to 3 s)
# for it to leave the process list.  The bound only limits how long a leak takes to show; one that was left runs 5 s or more.
test_a_quick_command_leaves_no_sleep() {
    _ms=$((5000 + $$ % 5000))
    _s=$((_ms / 1000)).$((_ms % 1000))
    case $_s in *.?) _s=${_s%.?}.00${_s##*.} ;; *.??) _s=${_s%.??}.0${_s##*.} ;; esac
    i=0; while [ "$i" -lt 20 ]; do proc.limit "$_s" true; i=$((i + 1)); done
    proc.until -t 3 _none_running "sleep $_s"
    _n=$(ps -ax -o command= | grep -cxF "sleep $_s")
    assert_eq 0 "$_n" "watchdog sleeps left running"
}

# a command that ends by a signal of its own is not a time-out (nc on SIGPIPE used to read as one)
test_a_signal_of_its_own_is_not_a_timeout() {
    proc.limit 3 sh -c 'kill -PIPE $$'; assert_eq 141 $?
}

# a command killed at its time limit leaves nothing on stderr (bash 3.2 reported the killed job there)
test_a_kill_is_silent() {
    run "proc.limit 0.2 sleep 3"; assert_eq 124 "$RC"; assert_eq '' "$ERR"
}

test_status_2_and_nothing_run_for_bad_arguments() {
    proc.limit; _a=$?
    proc.limit 1; _b=$?
    proc.limit x true; _c=$?
    proc.limit 1 no_such_command_shlibs_xyz; _d=$?
    proc.limit -1 true; _e=$?
    assert_eq 22222 "$_a$_b$_c$_d$_e"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # the fork for true, the watchdog (a sh and its sleep's sh), the wait, the watchdog's end, one rm
    assert_perf 60000 10 'proc.limit 10 true'
}
