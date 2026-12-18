# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Runs one test file in the shell that executes this script.
#   <shell> test/framework/harness.sh TESTFILE        (cwd = repository root)
#
# A test file starts with header lines naming what to import, then defines
# functions called test_*; optional setup / teardown run around each test:
#
#   # import: data.map
#   test_set_get() { data.map.declare T; data.map.set T k v; data.map.get T k r; assert_eq v "$r"; }
#
# Imports happen before the file is read, because shlibs functions are aliases
# and an alias only exists for code defined after the import.
# teardown runs however the test ends (an EXIT trap; see __t_exec), and a background process the
# test starts is registered with t_track PID (framework/assert.sh) so the harness can stop it.
# A module's test file must define a test_perf* test (checked at the end).
# Output is a line protocol for run.sh:  "@@ STATUS name", detail lines, "@@ END".

TEST_FILE=$1
TEST_ROOT=$(pwd)
: "${TEST_SHELL:=unknown}"

# test/shells.conf can name the libraries and modules a shell does not run yet (skip=SELECTOR,...; run.sh
# passes them as TEST_SHELL_SKIP): their test files are reported as one skipped entry, without loading
# anything.
if [ -n "${TEST_SHELL_SKIP:-}" ]; then
    __t_label=${TEST_FILE##*/test/unit/}
    __t_label=$(printf '%s' "${__t_label%.test.sh}" | tr / .)
    __t_rest=$TEST_SHELL_SKIP,
    while [ -n "$__t_rest" ]; do
        __t_e=${__t_rest%%,*} __t_rest=${__t_rest#*,}
        case $__t_label in
            "$__t_e"|"$__t_e".*)
                printf '@@ SKIP all\n  %s is not ported to %s yet (test/shells.conf)\n@@ END\n' "$__t_e" "$TEST_SHELL"
                exit 0
                ;;
        esac
    done
fi

TEST_TMP=$(mktemp -d "${TMPDIR:-/tmp}/shlibs-test.XXXXXX")
trap 'rm -rf "$TEST_TMP"' EXIT

. ./test/framework/compat.sh

# dash cannot tell where a sourced file is: name the loader (see __shlibs_locate in shlibs)
SHLIBS_SRC=$PWD/shlibs
. ./shlibs
shlibs.import time.now      # the clock for perf / assert_perf (test/framework/assert.sh)
# the harness's own processes: the test job (proc.wait, proc.stop -t), what t_track registered (proc.stop)
shlibs.import proc.wait proc.stop

sed -n 's/^# *import: *//p' "$TEST_FILE" > "$TEST_TMP/imports"
# Import the test's modules together; repeated import calls can crash ksh93's source/locals machinery.
set --
while IFS= read -r __t_mod; do
    [ -n "$__t_mod" ] && set -- "$@" "$__t_mod"
done < "$TEST_TMP/imports"
shlibs.import "$@"

. ./test/framework/assert.sh
# ksh93 reads a test file through shlibs.source (__t_source, framework/compat.sh); the others with `.`
if command -v __t_source >/dev/null 2>&1; then __t_source "$TEST_FILE"; else . "$TEST_FILE"; fi

printf '@@ INFO %s %s\n' "$TEST_SHELL" "${SHLIBS_SHELL_VERSION:-?}"

__t_exec() {
    __t_dir="$TEST_TMP/$1"
    mkdir -p "$__t_dir"
    (
        cd "$__t_dir" || exit 1
        TEST_DIR=$__t_dir
        __T_FAILS=0 __T_MSGS='' __T_NOTES='' __T_SKIP='' __T_XFAIL=''
        # teardown runs exactly once: after the test, or from the EXIT trap when the test (or its
        # setup) exits early, crashes the shell with an error (bash, dash; zsh leaves on an
        # expansion error without running any trap), or is stopped by a signal.  What t_track
        # registered is stopped by the harness in every case (__t_sweep).  Servers
        # and other processes a test starts are stopped in its teardown, so a test that ends any
        # other way must not leak them.  dash runs an EXIT trap on a signal only when the signal is
        # trapped too, so the signals become an exit.
        __t_torn=0
        __t_teardown() {
            [ "$__t_torn" = 0 ] || return 0
            __t_torn=1
            if __t_is_function teardown; then teardown; fi
        }
        trap '__t_teardown' EXIT
        trap 'exit 129' HUP
        trap 'exit 130' INT
        trap 'exit 143' TERM
        if __t_is_function setup; then setup; fi
        "$1"
        __t_teardown
        if [ -n "$__T_SKIP" ]; then
            __st=SKIP; __why=$__T_SKIP
        elif [ "$__T_FAILS" -gt 0 ]; then
            if [ -n "$__T_XFAIL" ]; then __st=XFAIL; __why=$__T_XFAIL; else __st=FAIL; __why=; fi
        else
            if [ -n "$__T_XFAIL" ]; then __st=XPASS; __why=$__T_XFAIL; else __st=PASS; __why=; fi
        fi
        printf '%s\n' "$__st" > "$__t_dir/.status"
        { [ -n "$__why" ] && printf '  %s\n' "$__why"; printf '%s%s' "$__T_MSGS" "$__T_NOTES"; } > "$__t_dir/.detail"
    ) > "$__t_dir/.stdout" 2> "$__t_dir/.stderr" < /dev/null &
    # The test runs as a background job so that a signal to this harness (run.sh stopping, a
    # timeout, ^C) can be passed on to it: its EXIT trap then runs teardown.  wait returns early
    # when a trapped signal arrives, so wait again for the teardown to finish.
    __t_pid=$!
    __proc_wait "$__t_pid"       # (the function, not the alias: see __t_clock in assert.sh)
    __t_pid=
    __t_sweep "$__t_dir"

    if [ -f "$__t_dir/.status" ]; then
        __st=$(cat "$__t_dir/.status")
        printf '@@ %s %s\n' "$__st" "$1"
        cat "$__t_dir/.detail"
        if [ "$__st" = FAIL ]; then
            for __f in stdout stderr; do
                if [ -s "$__t_dir/.$__f" ]; then
                    printf '  [%s]\n' "$__f"; head -n 8 "$__t_dir/.$__f" | sed 's/^/    /'
                fi
            done
        fi
    elif [ -f "$__t_dir/.xfail" ]; then
        printf '@@ XFAIL %s\n  %s\n  - the test crashed its shell (expected)\n' "$1" "$(cat "$__t_dir/.xfail")"
    else
        printf '@@ FAIL %s\n  test did not finish (exited early or crashed)\n' "$1"
        head -n 8 "$__t_dir/.stderr" 2>/dev/null | sed 's/^/    /'
    fi
}

# __t_sweep DIR: stop the processes the test registered with t_track that are still running (its
# teardown normally stopped them already): proc.stop -k 1, so TERM, then KILL for any that have not
# ended a second later (they are not the harness's children: proc.gone looks for their end).
__t_sweep() {
    [ -s "$1/.pids" ] || return 0
    __t_left=
    while IFS= read -r __t_p; do
        case $__t_p in ''|*[!0123456789]*) continue ;; esac
        kill -0 "$__t_p" 2>/dev/null && __t_left="$__t_left $__t_p"
    done <"$1/.pids"
    : > "$1/.pids"
    [ -z "$__t_left" ] || eval "__proc_stop -k 1 $__t_left"     # digits only: eval splits them in zsh too
    return 0
}

# A signal to the harness stops the running test (which tears itself down), then the harness.
__t_pid=
# A shell runs a trap only when its foreground command has finished, so the test's own children (a
# sleep, a client waiting on a server) are stopped too; the test's teardown then stops the rest.  A
# test that has not ended 3 s later (a teardown that hangs, a process that ignores TERM) is KILLed with
# what it started, so the harness never waits on it for good: proc.stop -t -k 3, which TERMs the test's
# whole tree at once, waits for the test job and KILLs what is left after the grace.
__t_stop() {
    if [ -n "$__t_pid" ]; then
        __proc_stop -t -k 3 "$__t_pid"
        __t_sweep "$__t_dir"
    fi
    exit "$1"
}
trap '__t_stop 129' HUP
trap '__t_stop 130' INT
trap '__t_stop 143' TERM

for __t_name in $(__t_functions test_); do
    # TEST_ONLY="test_a test_b": run just these tests (run.sh reruns a perf test this way)
    if [ -n "${TEST_ONLY:-}" ]; then
        case " $TEST_ONLY " in *" $__t_name "*) ;; *) continue ;; esac
    fi
    # run.sh -P: report the performance tests as skipped without running them
    case $__t_name in
        test_perf*)
            if [ "${TEST_NO_PERF:-0}" = 1 ]; then
                printf '@@ SKIP %s\n  performance tests not run (test/run.sh -P)\n' "$__t_name"
                continue
            fi
            # run.sh found the host busy before it started: a measurement now would be of the other work
            if [ -n "${TEST_HOST_BUSY:-}" ]; then
                printf '@@ SKIP %s\n  host busy (%s): performance not measured\n' "$__t_name" "$TEST_HOST_BUSY"
                continue
            fi ;;
    esac
    # "@@ RUN name": the test now running, so a file that is still going (or never finishes) shows
    # where it is (run.sh's log names each job's output file)
    printf '@@ RUN %s\n' "$__t_name"
    __t_exec "$__t_name"
done

# Every module's test file must have a performance test (test_perf*).  A module is
# lib/<library>/<function>, so test/unit/<library>/<function>.test.sh is checked
# when lib/<library>/<function> or a per-shell variant of it exists.
__t_lib=${TEST_FILE%/*}; __t_lib=${__t_lib##*/}
__t_fn=${TEST_FILE##*/}; __t_fn=${__t_fn%.test.sh}
# No glob here: zsh aborts the script on a pattern that matches nothing.
if [ -z "${TEST_ONLY:-}" ] && [ -z "$(__t_functions test_perf)" ] &&
   ls "$TEST_ROOT/lib/$__t_lib" 2>/dev/null | grep -Eq "^$__t_fn(\.|\$)"; then
    printf '@@ FAIL test_perf\n  - no performance test: lib/%s/%s needs a test_perf* test using assert_perf\n' "$__t_lib" "$__t_fn"
fi
printf '@@ END\n'
