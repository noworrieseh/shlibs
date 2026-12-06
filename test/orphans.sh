#!/bin/sh
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# test/orphans.sh [-a] [-k] [-q]
#
# Find the processes an earlier test run left behind, or with -a every test process, running tests
# included, and with -k stop them.  Run it before you start tests when nothing else is testing, or use
# test/run.sh -o, which runs `test/orphans.sh -k` first.  It is never automatic: other runs (other
# agents, other terminals) may be testing at the same time.
#
#   -a   all test processes, not only orphans: every test/run.sh of a shlibs checkout that is running
#        (this one or another), with everything under it, and every test process wherever it is
#   -k   stop them: TERM, then KILL whatever is still there after 3 seconds
#   -q   print nothing when there are none (the list and what was stopped are still shown)
#   -h   this help
#
# A test process is one of:
#   - a test server or fixture: anything running a file of $ROOT/test/support/ (http_server.py,
#     requests_server.py, net_fixture.py ...);
#   - openssl s_server as test/support/certs.sh starts it (-cert leaf.pem -key leaf.key -www), when
#     its working directory is a test directory (shlibs-test.*), checked with lsof where it exists;
#   - the test harness, test/framework/harness.sh;
#   - the supervisors of lib/net/tcp's connections (net.tcp.open in sh, net.tcp.helper: shlibs-ext-supervise,
#     shlibs-tcp-helper in older checkouts) and lib/net's watchdogs (shlibs-ext-watchdog,
#     shlibs-ext-handshakewatch, shlibs-ext-gnutls-watch, and their shlibs-ext-watchdog-sleep before it execs sleep).
# It is an orphan when no test/run.sh is among its ancestors any more: its run ended or was killed
# before the test's teardown stopped it (a test that exits or crashes skips teardown).  Everything
# an orphan started (ncat, od, sleep ...) is an orphan too.  A test run that is still going, in this
# checkout or another, keeps its run.sh above its processes, so without -a it is never touched.
#
# -a is for when tests are still running and all of them must stop: a run started in the background
# and forgotten, one that hangs, the runs of several agents, a harness started without run.sh.  A
# test/run.sh is taken when its working directory (run.sh moves to its checkout) holds shlibs and
# test/framework/harness.sh, checked with lsof; one that cannot be checked is named and left alone.
# A test server or fixture is also taken from another checkout (a git worktree) when its file in
# test/support/ has the name of one of this checkout's.
# What started a run (a terminal, an agent's shell, a script that loops over runs) is not a test
# process and is not stopped: it is named, and with -k, when test processes are still starting after
# three rounds of stopping them, it is named as what keeps starting them, for you to stop.
# This script, the shells that started it and what it starts are never taken.
#
# When it finds any it writes a log, test/logs/orphans-YYYYMMDD-HHMMSS-PID.log (logs there older
# than 24 hours are removed first): when and how it was run and by what (test/run.sh -o, a terminal),
# each process with its parent, age, kind (left by a run, started by one of them, a running run.sh,
# under a running run.sh) and working directory, then, with -k, what TERM stopped, what needed KILL
# and what survived.  A check that finds nothing writes no log.
#
# Exit status: 0 when there are none (or -k stopped all of them); 1 when there are some and -k was not
# given, or some survived -k, or (-a) test processes kept starting; 2 for a usage error or when ps
# cannot be read.
#
# POSIX sh and awk, so it runs anywhere test/run.sh does; ps -A -o pid= -o ppid= -o command= is
# understood by macOS and procps (Linux) alike.

usage() { sed -n '2,/^#   -h/s/^# \{0,1\}//p' "$0"; }

ALL=0 KILL=0 QUIET=0 ARGS="$*"
while getopts akqh opt; do
    case $opt in
        a) ALL=1 ;;
        k) KILL=1 ;;
        q) QUIET=1 ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done
shift $((OPTIND - 1))
[ $# -eq 0 ] || { usage >&2; exit 2; }

ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 2
# the names of the files in test/support, for -a (space separated)
SUPNAMES=$(ls "$ROOT/test/support" 2>/dev/null | tr '\n' ' ')

# scan_ps LIST_RUNS [RUNS]
#   LIST_RUNS=1: the running test/run.sh processes, one "PID<TAB>PPID<TAB>COMMAND" line each.
#   LIST_RUNS=0: the test processes, one "PID<TAB>KIND<TAB>PPID<TAB>ELAPSED<TAB>COMMAND" line each.
#     KIND is test (an orphan), child (started by one of the others), tls? (an openssl s_server whose
#     working directory is checked below), and with -a also run (a test/run.sh among RUNS, its PIDs
#     space separated), live (a test process under a running test/run.sh) or tls?live.
scan_ps() {
    ps -A -o pid= -o ppid= -o etime= -o command= 2>/dev/null | awk -v root="$ROOT" -v self="$$" \
        -v all="$ALL" -v listruns="$1" -v runs=" ${2-} " -v supnames=" $SUPNAMES " '
        {
            pid = $1; ppid = $2; age[pid] = $3
            $1 = ""; $2 = ""; $3 = ""; sub(/^ +/, "")
            cmd[pid] = $0; par[pid] = ppid; order[++n] = pid
        }
        # the file a process runs: its program, or the script after an interpreter (sh, bash,
        # dash, zsh, python*, perl), skipping any options before it.  Only this is matched, so
        # a command that merely mentions a test path (a grep, an editor, this script) is no test.
        function prog(c,   w, m, i, b) {
            m = split(c, w, / +/)
            b = w[1]; sub(/.*\//, "", b)
            if (b !~ /^(-?(sh|bash|dash|zsh)|python[0-9.]*|perl)$/) return w[1]
            for (i = 2; i <= m; i++) if (w[i] !~ /^-/) return w[i]
            return ""
        }
        function isrun(c,   f) { f = prog(c); return f ~ /(^|\/)test\/run\.sh$/ }
        function kind(c,   f, b) {
            f = prog(c)
            if (index(f, root "/test/support/") == 1 || index(f, "test/support/") == 1) return "test"
            # -a: a support file of another checkout (a worktree), known by the names of this one`s
            if (all && f ~ /\/test\/support\/[^\/]+$/) { b = f; sub(/.*\//, "", b); if (index(supnames, " " b " ")) return "test" }
            if (f ~ /(^|\/)test\/framework\/harness\.sh$/) return "test"
            # the supervisors are `sh -c SCRIPT shlibs-ext-supervise DIR PID ...` (shlibs-tcp-helper before
            # lib/ext): the name is their $0
            if (c ~ /^[^ ]*sh -c .* shlibs-((tcp|requests)-helper|ext-supervise) \/[^ ]* [0-9]+( |$)/) return "test"
            # the watchdogs: `sh -c SCRIPT shlibs-ext-watchdog SECONDS FLAGFILE PID` and the like
            if (c ~ /^[^ ]*sh -c .* shlibs-ext-(watchdog|watchdog-sleep|handshakewatch|gnutls-watch) /) return "test"
            if (f ~ /(^|\/)openssl$/ && c ~ / s_server .*-cert leaf\.pem -key leaf\.key -www/) return "tls?"
            return ""
        }
        # a live test/run.sh above PID (the walk stops at PID 1, or after 200 steps)
        function underrun(p,   q, k) {
            q = par[p]; k = 0
            while (q != "" && q > 1 && k < 200) {
                if (isrun(cmd[q])) return 1
                q = par[q]; k++
            }
            return 0
        }
        END {
            # never this script, the shells that started it, what it started (ps, awk), or a
            # subshell of those shells (a fork shows the command line of its parent until it execs)
            q = self; k = 0
            while (q != "" && q > 1 && k < 200) { mine[q] = 1; q = par[q]; k++ }
            do {
                more = 0
                for (i = 1; i <= n; i++) {
                    p = order[i]
                    if (p in mine) continue
                    if (par[p] == self || (par[p] in kid)) { mine[p] = kid[p] = 1; more = 1 }
                    else if ((par[p] in mine) && cmd[p] == cmd[par[p]]) { mine[p] = kid[p] = 1; more = 1 }
                }
            } while (more)
            if (listruns) {
                for (i = 1; i <= n; i++) {
                    p = order[i]
                    # not a subshell of a run.sh (its jobs): it goes with its run
                    if (!(p in mine) && isrun(cmd[p]) && !isrun(cmd[par[p]])) printf "%s\t%s\t%s\n", p, par[p], cmd[p]
                }
                exit
            }
            for (i = 1; i <= n; i++) {
                p = order[i]
                if (p in mine) continue
                if (isrun(cmd[p])) { if (all && index(runs, " " p " ")) top[p] = "run"; continue }
                k = kind(cmd[p])
                if (k == "") continue
                if (!underrun(p)) top[p] = k
                else if (all) top[p] = (k == "test" ? "live" : "tls?live")
            }
            # what one of them started is taken too
            for (i = 1; i <= n; i++) if (order[i] in top) orph[order[i]] = top[order[i]]
            do {
                more = 0
                for (i = 1; i <= n; i++) {
                    p = order[i]
                    if (!(p in orph) && !(p in mine) && (par[p] in orph)) { orph[p] = "child"; more = 1 }
                }
            } while (more)
            for (i = 1; i <= n; i++) {
                p = order[i]
                if (p in orph) printf "%s\t%s\t%s\t%s\t%s\n", p, orph[p], par[p], age[p], cmd[p]
            }
        }'
}

# the working directory of PID, where lsof can tell (empty otherwise)
cwd_of() {
    command -v lsof >/dev/null 2>&1 || return 0
    lsof -a -p "$1" -d cwd -Fn 2>/dev/null | sed -n 's/^n//p' | head -n 1
}

# log LINE...: append to this check's log (none until something is found)
LOG=
log() { [ -z "$LOG" ] || printf '%s\n' "$*" >> "$LOG"; }

TAB=$(printf '\t')
NL='
'

# find_runs (-a): RUNS, the PIDs of the running test/run.sh processes of a shlibs checkout, and
# RUN_NOTE, a line for each running test/run.sh: where it runs and what started it, or why it is left
RUNS= RUN_NOTE=
find_runs() {
    RUNS= RUN_NOTE=
    while IFS=$TAB read -r rpid rppid rcmd; do
        [ -n "$rpid" ] || continue
        rdir=$(cwd_of "$rpid")
        if [ -n "$rdir" ] && [ -f "$rdir/shlibs" ] && [ -f "$rdir/test/framework/harness.sh" ]; then
            RUNS="$RUNS $rpid"
            RUN_NOTE="$RUN_NOTE  run $rpid in $rdir, started by $rppid: $(ps -o command= -p "$rppid" 2>/dev/null | cut -c1-150)$NL"
        elif [ -n "$rdir" ]; then
            RUN_NOTE="$RUN_NOTE  left alone: $rpid ($rcmd) runs in $rdir, not a shlibs checkout$NL"
        else
            RUN_NOTE="$RUN_NOTE  left alone: $rpid ($rcmd), its directory could not be read (lsof)$NL"
        fi
    done <<EOF
$(scan_ps 1)
EOF
}

# scan: LIST ("PID<TAB>COMMAND" lines), DETAIL (for the log) and COUNT of what is to be taken
scan() {
    LIST= DETAIL=
    [ "$ALL" -eq 1 ] && find_runs
    while IFS=$TAB read -r pid what ppid age cmd; do
        [ -n "$pid" ] || continue
        dir=
        case $what in
            'tls?'*)
                # only an s_server started in a test directory; with no lsof, the arguments have to do
                dir=$(cwd_of "$pid")
                case $dir in ''|*/shlibs-test.*) ;; *) continue ;; esac ;;
        esac
        case $what in
            child)    what="started by $ppid, one of these" ;;
            run)      what="a running test/run.sh" ;;
            live|*live) what="under a running test/run.sh" ;;
            *)        what="left by a run" ;;
        esac
        LIST=$LIST$pid$TAB$cmd$NL
        DETAIL="$DETAIL  $pid  parent $ppid, running $age, $what${dir:+, in $dir}$NL      $cmd$NL"
    done <<EOF
$(scan_ps 0 "$RUNS")
EOF
    COUNT=$(printf '%s' "$LIST" | grep -c .)
}

# show: the list, on stderr
show() {
    printf '%s' "$LIST" | while IFS=$TAB read -r pid cmd; do
        printf '  %7s  %.150s\n' "$pid" "$cmd" >&2
    done
}

# stop: TERM what LIST names, then KILL what is still there after 3 seconds (status 1 when some
# survive, named on stderr)
stop() {
    PIDS=$(printf '%s' "$LIST" | cut -f1 | tr '\n' ' ')
    # shellcheck disable=SC2086
    kill -TERM $PIDS 2>/dev/null
    log "$(date +%H:%M:%S) TERM:$( for p in $PIDS; do printf ' %s' "$p"; done)"
    n=0
    while [ "$n" -lt 30 ]; do
        left=
        for p in $PIDS; do kill -0 "$p" 2>/dev/null && left="$left $p"; done
        [ -n "$left" ] || break
        sleep 0.1
        n=$((n + 1))
    done
    [ -n "$left" ] || return 0
    # shellcheck disable=SC2086
    kill -KILL $left 2>/dev/null
    log "$(date +%H:%M:%S) KILL (still running 3 s after TERM):$left"
    sleep 0.2
    still=
    for p in $left; do kill -0 "$p" 2>/dev/null && still="$still $p"; done
    [ -n "$still" ] || return 0
    log "result:   could not stop:$still"
    echo "test/orphans.sh: could not stop:$still" >&2
    return 1
}

if [ "$ALL" -eq 1 ]; then WHAT="test process(es)"; else WHAT="orphan test process(es)"; fi

ps -A -o pid= >/dev/null 2>&1 || { echo "test/orphans.sh: cannot read the process list (ps)" >&2; exit 2; }
scan

if [ "$COUNT" -eq 0 ]; then
    if [ "$QUIET" -eq 0 ]; then
        if [ "$ALL" -eq 1 ]; then echo "test/orphans.sh: no test processes"
        else echo "test/orphans.sh: no orphan test processes"; fi
        [ -n "$RUN_NOTE" ] && printf '%s' "$RUN_NOTE"
    fi
    exit 0
fi

# the log: test/logs/orphans-YYYYMMDD-HHMMSS-PID.log, after removing those over 24 hours old
if mkdir -p "$ROOT/test/logs" 2>/dev/null; then
    find "$ROOT/test/logs" -type f -name '*.log' -mmin +1440 -exec rm -f {} + 2>/dev/null
    LOG=$ROOT/test/logs/orphans-$(date +%Y%m%d-%H%M%S)-$$.log
    {
        echo "# test/orphans.sh log"
        echo "command:  test/orphans.sh${ARGS:+ $ARGS}"
        echo "started:  $(date '+%Y-%m-%d %H:%M:%S %z')"
        echo "pid:      $$, run by $PPID: $(ps -o command= -p "$PPID" 2>/dev/null)"
        echo "root:     $ROOT"
        if [ "$ALL" -eq 1 ]; then echo "mode:     all test processes, running tests included (-a)"; fi
        [ -n "$RUN_NOTE" ] && { echo "runs:"; printf '%s' "$RUN_NOTE"; }
        echo "found:    $COUNT $WHAT"
        printf '%s' "$DETAIL"
    } > "$LOG" 2>/dev/null || LOG=
fi

if [ "$ALL" -eq 1 ]; then
    echo "test/orphans.sh: $COUNT test process(es), running tests included:" >&2
else
    echo "test/orphans.sh: $COUNT orphan test process(es), left by a test run that is no longer running:" >&2
fi
show
[ -n "$RUN_NOTE" ] && { echo "test/orphans.sh: test runs:" >&2; printf '%s' "$RUN_NOTE" >&2; }

[ -z "$LOG" ] || echo "test/orphans.sh: log: ${LOG#$ROOT/}" >&2
[ "$KILL" -eq 1 ] || { log "result:   listed only (no -k); none stopped"; echo "test/orphans.sh: run with -k to stop them" >&2; exit 1; }

# Stop them.  With -a, look again: what started a run (a script looping over runs) may start another,
# and a test may have started a process between the list and the TERM.  Three rounds at most.
TOTAL=0 ROUND=1
while :; do
    stop || exit 1
    TOTAL=$((TOTAL + COUNT))
    [ "$ALL" -eq 1 ] || break
    sleep 0.5
    scan
    [ "$COUNT" -gt 0 ] || break
    if [ "$ROUND" -ge 3 ]; then
        log "result:   stopped $TOTAL, but test processes are still starting after $ROUND rounds"
        log "$DETAIL"
        echo "test/orphans.sh: stopped $TOTAL, but $COUNT more started after $ROUND rounds:" >&2
        show
        echo "test/orphans.sh: something keeps starting test runs; stop it first:" >&2
        printf '%s' "$RUN_NOTE" >&2
        exit 1
    fi
    ROUND=$((ROUND + 1))
    log "round $ROUND: $COUNT more started meanwhile"
    [ -n "$RUN_NOTE" ] && log "$RUN_NOTE"
    log "$DETAIL"
    echo "test/orphans.sh: $COUNT more started meanwhile; stopping them too:" >&2
    show
done
log "result:   stopped all $TOTAL"
echo "test/orphans.sh: stopped $TOTAL $WHAT" >&2
exit 0
