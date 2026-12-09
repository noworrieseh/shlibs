# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Assertions for shlibs tests.  Sourced by harness.sh after shlibs is loaded.
# A test passes when it finishes with no failed assertion.
#
#   assert_eq EXPECTED ACTUAL [MSG]       strings equal
#   assert_ne UNEXPECTED ACTUAL [MSG]
#   assert_empty VALUE [MSG]              / assert_nonempty VALUE [MSG]
#   assert_contains HAYSTACK NEEDLE [MSG]
#   assert_match VALUE ERE [MSG]          extended regex (via grep -E)
#   assert_ok 'cmd string' [MSG]          command exits 0
#   assert_fails 'cmd string' [MSG]       command exits non-zero
#   assert_rc N 'cmd string' [MSG]        command exits with N
#   assert_out EXPECTED 'cmd string'      stdout equals EXPECTED (trailing newlines ignored)
#   assert_file PATH / assert_no_file PATH
#   assert_no_vars PREFIX [MSG]           no variable whose name starts with PREFIX is set (for
#                                         code that must clean up after itself: data.map.undeclare,
#                                         json.free); the failure lists the names
#   fail MSG                              record a failure
#
#   run_allow_missing 'cmd'   like run, but exit 127 (command not found) is not a failure
#   run 'cmd string'     run in the current shell (so aliases expand and variables
#                        it sets are kept); sets OUT (exact stdout), OUTL (stdout
#                        without trailing newlines), ERR (stderr) and RC
#   skip_on "SHELLS" REASON   returns 0 and marks the test skipped on those shells:
#                             skip_on "zsh bash3" "needs namerefs" && return 0
#   skip_if_busy REASON       returns 0 and marks the test skipped when test/run.sh found the host
#                             busy before it started (TEST_HOST_BUSY; run.sh -L), for a test whose
#                             result depends on time: skip_if_busy "the proxy closes an idle tunnel
#                             after 15 s" && return 0.  The test_perf* tests are skipped then anyway
#   xfail_on "SHELLS" REASON  expected failure on those shells (reported, not an error;
#                             reported as XPASS if it unexpectedly passes)
#   fixture NAME CONTENT      create $TEST_DIR/NAME and print its path
#   (waiting for another process: the tests use lib/proc, as library code does: proc.wait for a
#   child, a latch (proc.latch) for what a process can announce, proc.popen for a command's output
#   on a descriptor, and proc.until / proc.gone for what no process announces.  See "No timing
#   guesses in tests" in AGENTS.md)
#   note MSG                  add MSG to the test's report, shown by test/run.sh -v
#                             (benchmarks use it for their figures)
#
# Performance (every module's test file has a test_perf* test; see "Performance tests" in AGENTS.md):
#   assert_perf MAX_US N 'cmd' [MSG]   cmd must cost at most MAX_US microseconds per
#                        call (MAX_US may have decimals: 2.5).  The budget is
#                        multiplied by TEST_PERF_SCALE (run.sh -p); 0 skips the test.
#                        The measured figure is shown by run.sh -v.
#   perf N 'cmd'         run cmd N times and set PERF_US to the microseconds per call
#                        (e.g. 1.25): best of 3 runs, loop overhead subtracted.
#                        cmd is eval'd, so aliases expand; its stdout is discarded.
# Variables: TEST_SHELL (bash, bash3, zsh, ...), TEST_SHELL_CMD (path of that shell,
# for tests that run a script with it), TEST_DIR (per-test scratch dir,
# also the working directory), TEST_ROOT (repository root).

__t_nl='
'

__t_fail() {
    __T_FAILS=$((__T_FAILS + 1))
    __T_MSGS="${__T_MSGS}  - $1${__t_nl}"
}

fail() { __t_fail "$1"; }

assert_eq() {
    [ "$1" = "$2" ] && return 0
    __t_fail "${3:+$3: }expected [$1] got [$2]"
}

assert_ne() {
    [ "$1" != "$2" ] && return 0
    __t_fail "${3:+$3: }expected a value other than [$1]"
}

assert_empty() {
    [ -z "$1" ] && return 0
    __t_fail "${2:+$2: }expected empty, got [$1]"
}

assert_nonempty() {
    [ -n "$1" ] && return 0
    __t_fail "${2:+$2: }expected a non-empty value"
}

assert_contains() {
    case "$1" in *"$2"*) return 0 ;; esac
    __t_fail "${3:+$3: }[$1] does not contain [$2]"
}

assert_match() {
    printf '%s' "$1" | grep -Eq -- "$2" && return 0
    __t_fail "${3:+$3: }[$1] does not match /$2/"
}

# t_track PID...: a background process this test started (a server, a helper).  The harness stops
# any that are still running when the test ends, however it ends: teardown can be skipped when a
# shell error ends the test (zsh runs no EXIT trap then) or when the test's shell is killed.
t_track() {
    for __tt_p in "$@"; do printf '%s\n' "$__tt_p" >> "$TEST_DIR/.pids"; done
}

run() {
    __r_out="$TEST_DIR/.run.out"
    __r_err="$TEST_DIR/.run.err"
    eval "$1" >"$__r_out" 2>"$__r_err"
    RC=$?
    OUT=$(cat "$__r_out"; printf x); OUT=${OUT%x}
    ERR=$(cat "$__r_err"; printf x); ERR=${ERR%x}
    OUTL=$OUT
    while [ "${OUTL%"$__t_nl"}" != "$OUTL" ]; do OUTL=${OUTL%"$__t_nl"}; done
    # a missing command is almost always a broken alias or import: fail loudly
    # unless the test says it is expecting that (run_allow_missing)
    if [ "$RC" -eq 127 ] && [ -z "${__t_allow_missing:-}" ]; then
        case "$ERR" in *"not found"*) __t_fail "command not found: $1" ;; esac
    fi
    return 0
}

run_allow_missing() {
    __t_allow_missing=1
    run "$1"
    __t_allow_missing=
}

assert_ok() {
    run "$1"
    [ "$RC" -eq 0 ] && return 0
    __t_fail "${2:+$2: }'$1' exited $RC, expected 0"
}

assert_fails() {
    run "$1"
    [ "$RC" -ne 0 ] && [ "$RC" -ne 127 ] && return 0
    __t_fail "${2:+$2: }'$1' exited $RC, expected a failure status"
}

assert_rc() {
    run "$2"
    [ "$RC" -eq "$1" ] && return 0
    __t_fail "${3:+$3: }'$2' exited $RC, expected $1"
}

assert_out() {
    run "$2"
    [ "$OUTL" = "$1" ] && return 0
    __t_fail "${3:+$3: }'$2' printed [$OUTL], expected [$1]"
}

assert_no_vars() {
    if [ -z "$1" ]; then
        __t_fail "assert_no_vars: no PREFIX"
        return 0
    fi
    __t_nv=$(__t_vars "$1")
    [ -z "$__t_nv" ] && return 0
    __t_fail "${2:+$2: }variables left: ${__t_nv//$__t_nl/ }"
}

assert_file()    { [ -e "$1" ] && return 0; __t_fail "file does not exist: $1"; }
assert_no_file() { [ ! -e "$1" ] && return 0; __t_fail "file should not exist: $1"; }

__t_shell_in() {
    case " $1 " in
        *" $TEST_SHELL "*|*" all "*) return 0 ;;
    esac
    return 1
}

skip_on() {
    __t_shell_in "$1" || return 1
    __T_SKIP=$2
    return 0
}

skip_if_busy() {
    [ -n "${TEST_HOST_BUSY:-}" ] || return 1
    __T_SKIP="host busy ($TEST_HOST_BUSY): $1"
    return 0
}

xfail_on() {
    if __t_shell_in "$1"; then
        __T_XFAIL=$2
        # also recorded in a file, so a test that kills its shell is still an XFAIL
        printf '%s' "$2" > "$TEST_DIR/.xfail"
    fi
    return 0
}

note() { __T_NOTES="${__T_NOTES}  $1${__t_nl}"; }

fixture() {
    printf '%s' "$2" > "$TEST_DIR/$1"
    printf '%s\n' "$TEST_DIR/$1"
}

# ---- performance -------------------------------------------------------------

# __t_clock: set __T_NOW to the current time in microseconds, with time.now (imported by
# harness.sh; called by its function name, since aliases defined after this file is read
# would not expand here).  Fails when the clock only has whole seconds, so the
# performance tests are skipped rather than measured with it.
__t_clock() { __time_now __T_NOW; }

# __t_centi VALUE: "2.5" -> __T_CENTI=250 (hundredths; at most two decimals kept)
__t_centi() {
    case $1 in
        *.*) __c_w=${1%%.*} __c_d=${1#*.}00 ;;
        *)   __c_w=$1 __c_d=00 ;;
    esac
    __c_t=${__c_d%"${__c_d#?}"}; __c_d=${__c_d#?}; __c_o=${__c_d%"${__c_d#?}"}
    __T_CENTI=$(( ${__c_w:-0} * 100 + __c_t * 10 + __c_o ))
}

# __t_fmt_centi N: 125 -> __T_FMT=1.25
__t_fmt_centi() {
    __f_r=$(( $1 % 100 ))
    [ "$__f_r" -lt 10 ] && __f_r=0$__f_r
    __T_FMT="$(( $1 / 100 )).$__f_r"
}

# __t_perf_loop COUNT BODY: run BODY COUNT times.  eval'd as one string so the
# aliases in BODY expand.
__t_perf_loop() {
    eval "__p_i=0
while [ \$__p_i -lt $1 ]; do
$2
__p_i=\$((__p_i + 1))
done" >/dev/null 2>>"$TEST_DIR/.perf.err"
}

perf() {
    PERF_US= PERF_CENTI=
    __t_clock || return 1
    __p_best= __p_r=0
    while [ "$__p_r" -lt 3 ]; do
        __t_clock; __p_t0=$__T_NOW
        __t_perf_loop "$1" ':'
        __t_clock; __p_t1=$__T_NOW
        __t_perf_loop "$1" "$2"
        __t_clock; __p_t2=$__T_NOW
        __p_net=$(( (__p_t2 - __p_t1) - (__p_t1 - __p_t0) ))
        [ "$__p_net" -lt 0 ] && __p_net=0
        if [ -z "$__p_best" ] || [ "$__p_net" -lt "$__p_best" ]; then __p_best=$__p_net; fi
        __p_r=$((__p_r + 1))
    done
    PERF_CENTI=$(( __p_best * 100 / $1 ))
    __t_fmt_centi "$PERF_CENTI"; PERF_US=$__T_FMT
    return 0
}

assert_perf() {
    __t_centi "${TEST_PERF_SCALE:-1}"; __a_scale=$__T_CENTI
    if [ "$__a_scale" -eq 0 ]; then __T_SKIP="performance tests disabled (TEST_PERF_SCALE=0)"; return 0; fi
    if ! __t_clock; then __T_SKIP="no microsecond clock (needs bash 5+, zsh or perl)"; return 0; fi
    # one plain run first: a missing command or broken alias fails here, not as a fast loop
    run "$3"
    [ "$RC" -eq 127 ] && { __t_fail "${4:+$4: }'$3' is not a command"; return 1; }
    __t_centi "$1"; __a_max=$(( __T_CENTI * __a_scale / 100 ))
    perf "$2" "$3"
    __t_fmt_centi "$__a_max"
    if [ "$PERF_CENTI" -le "$__a_max" ]; then
        __T_NOTES="${__T_NOTES}  perf ${4:-$3}: $PERF_US us/call (budget $__T_FMT)${__t_nl}"
        return 0
    fi
    __t_fail "${4:+$4: }'$3' took $PERF_US us/call, budget $__T_FMT us ($2 calls)"
}
