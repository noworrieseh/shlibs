#!/bin/sh
# test/orphans.sh [-k] [-q]
#
# Find the processes an earlier test run left behind, and with -k stop them.  Run it before you start
# tests when nothing else is testing, or use test/run.sh -o, which runs `test/orphans.sh -k` first.
# It is never automatic: other runs (other agents, other terminals) may be testing at the same time.
#
#   -k   stop the orphans: TERM, then KILL whatever is still there after 3 seconds
#   -q   print nothing when there are no orphans (the list and what was stopped are still shown)
#   -h   this help
#
# A test process is one of:
#   - a test server or fixture: anything running a file of $ROOT/test/support/ (http_server.py,
#     requests_server.py, net_fixture.py ...);
#   - openssl s_server as test/support/certs.sh starts it (-cert leaf.pem -key leaf.key -www), when
#     its working directory is a test directory (shlibs-test.*), checked with lsof where it exists;
#   - the test harness, test/framework/harness.sh;
#   - the supervisors of lib/net/tcp's connections (net.tcp.open in sh, net.tcp.helper: shlibs-tcp-helper).
# It is an orphan when no test/run.sh is among its ancestors any more: its run ended or was killed
# before the test's teardown stopped it (a test that exits or crashes skips teardown).  Everything
# an orphan started (ncat, od, sleep ...) is an orphan too.  A test run that is still going, in this
# checkout or another, keeps its run.sh above its processes, so it is never touched.
#
# When it finds orphans it writes a log, test/logs/orphans-YYYYMMDD-HHMMSS-PID.log (logs there older
# than 24 hours are removed first): when and how it was run and by what (test/run.sh -o, a terminal),
# each orphan with its parent, age, kind (left by a run, or started by one that was) and working
# directory, then, with -k, what TERM stopped, what needed KILL and what survived.  A check that finds
# nothing writes no log.
#
# Exit status: 0 when there are no orphans (or -k stopped all of them); 1 when there are orphans and
# -k was not given, or some survived -k; 2 for a usage error or when ps cannot be read.
#
# POSIX sh and awk, so it runs anywhere test/run.sh does; ps -A -o pid= -o ppid= -o command= is
# understood by macOS and procps (Linux) alike.

usage() { sed -n '2,10s/^# \{0,1\}//p' "$0"; }

KILL=0 QUIET=0 ARGS="$*"
while getopts kqh opt; do
    case $opt in
        k) KILL=1 ;;
        q) QUIET=1 ;;
        h) usage; exit 0 ;;
        *) usage >&2; exit 2 ;;
    esac
done
shift $((OPTIND - 1))
[ $# -eq 0 ] || { usage >&2; exit 2; }

ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 2

# orphans: one "PID<TAB>KIND<TAB>PPID<TAB>ELAPSED<TAB>COMMAND" line per orphan test process; KIND is
# test, child (started by an orphan) or tls? (an openssl s_server whose working directory is checked
# below)
orphans() {
    ps -A -o pid= -o ppid= -o etime= -o command= 2>/dev/null | awk -v root="$ROOT" -v self="$$" '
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
        function kind(c,   f) {
            f = prog(c)
            if (index(f, root "/test/support/") == 1 || index(f, "test/support/") == 1) return "test"
            if (f ~ /(^|\/)test\/framework\/harness\.sh$/) return "test"
            # the supervisors are `sh -c SCRIPT shlibs-tcp-helper DIR PID ...`: the name is their $0
            if (c ~ /^[^ ]*sh -c .* shlibs-(tcp|requests)-helper \/[^ ]* [0-9]+( |$)/) return "test"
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
            for (i = 1; i <= n; i++) {
                p = order[i]
                if ((p in mine) || isrun(cmd[p])) continue
                k = kind(cmd[p])
                if (k != "" && !underrun(p)) { top[p] = k }
            }
            # what an orphan started is an orphan too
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

# log LINE...: append to this check's log (none until orphans are found)
LOG=
log() { [ -z "$LOG" ] || printf '%s\n' "$*" >> "$LOG"; }

LIST= DETAIL=
TAB=$(printf '\t')
NL='
'
ps -A -o pid= >/dev/null 2>&1 || { echo "test/orphans.sh: cannot read the process list (ps)" >&2; exit 2; }
while IFS=$TAB read -r pid what ppid age cmd; do
    [ -n "$pid" ] || continue
    dir=
    if [ "$what" = 'tls?' ]; then
        # only an s_server started in a test directory; with no lsof, the arguments have to do
        dir=$(cwd_of "$pid")
        case $dir in ''|*/shlibs-test.*) ;; *) continue ;; esac
    fi
    case $what in child) what="started by orphan $ppid" ;; *) what="left by a run" ;; esac
    LIST=$LIST$pid$TAB$cmd$NL
    DETAIL="$DETAIL  $pid  parent $ppid, running $age, $what${dir:+, in $dir}$NL      $cmd$NL"
done <<EOF
$(orphans)
EOF

if [ -z "$LIST" ]; then
    [ "$QUIET" -eq 1 ] || echo "test/orphans.sh: no orphan test processes"
    exit 0
fi

COUNT=$(printf '%s' "$LIST" | grep -c .)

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
        echo "found:    $COUNT orphan test process(es)"
        printf '%s' "$DETAIL"
    } > "$LOG" 2>/dev/null || LOG=
fi

echo "test/orphans.sh: $COUNT orphan test process(es), left by a test run that is no longer running:" >&2
printf '%s' "$LIST" | while IFS=$TAB read -r pid cmd; do
    printf '  %7s  %.150s\n' "$pid" "$cmd" >&2
done

[ -z "$LOG" ] || echo "test/orphans.sh: log: ${LOG#$ROOT/}" >&2
[ "$KILL" -eq 1 ] || { log "result:   listed only (no -k); none stopped"; echo "test/orphans.sh: run with -k to stop them" >&2; exit 1; }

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
if [ -n "$left" ]; then
    # shellcheck disable=SC2086
    kill -KILL $left 2>/dev/null
    log "$(date +%H:%M:%S) KILL (still running 3 s after TERM):$left"
    sleep 0.2
    still=
    for p in $left; do kill -0 "$p" 2>/dev/null && still="$still $p"; done
    if [ -n "$still" ]; then
        log "result:   could not stop:$still"
        echo "test/orphans.sh: could not stop:$still" >&2
        exit 1
    fi
fi
log "result:   stopped all $COUNT"
echo "test/orphans.sh: stopped $COUNT orphan test process(es)" >&2
exit 0
