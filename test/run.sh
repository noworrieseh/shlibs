#!/usr/bin/env bash
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Run the shlibs unit tests in every configured shell.
#
#   test/run.sh [-o] [-D] [-d IMAGE] [-s "SHELLS"] [-j JOBS] [-p SCALE] [-P] [-L MAX] [-v] [-x] [-l] [-X SELECTOR]... [SELECTOR...]
#   test/run.sh -b [-o] [-d IMAGE] [-s "SHELLS"] [-j JOBS] [-X LIBRARY]... [LIBRARY...]
#
#   SELECTOR   a library (cmd), a module (data.map) or one function (data.map.get); default:
#              everything
#   -X SELECTOR  leave out what SELECTOR matches (the same forms); may be repeated, e.g.
#              test/run.sh -s bash -X shlibs.export -X cmd.  A SELECTOR that matches no test
#              file is an error, as it is without -X
#   Options may come before or after the selectors; after -- every word is a selector.
#   -D         also run the tests of deprecated libraries.  A library retired to lib/deprecated/<path>
#              keeps its tests at test/unit/<path> (lib/deprecated/DESIGN.md); without -D they are
#              left out, even when a selector names them (test/run.sh math is an error without -D)
#   -b         run the benchmarks in test/bench/<library>.bench.sh instead of the
#              unit tests, and show their figures (implies -v)
#   -s SHELLS  shells to use, e.g. "zsh bash" (default: all in test/shells.conf)
#   -d IMAGE   run in a docker container of IMAGE (ubuntu:24.04) instead of on this host: run.sh
#              starts itself there with the same options, this tree mounted at the same path, as
#              this user (not root).  The shells are the names in -s (default: every name in
#              test/shells.conf) taken as commands on the image's PATH, not the interpreters
#              test/shells.conf gives: bash is the image's bash, sh its sh; a name the image lacks is
#              skipped.  A name's skip= in test/shells.conf still applies.  The busy check (-L) uses
#              this host's load, read before the container starts; the log goes to test/logs as usual.
#              When test/docker/IMAGE exists (IMAGE as written, e.g. test/docker/ubuntu2204:latest), it
#              is IMAGE's Dockerfile: IMAGE is built from it first if it changed since IMAGE was built
#              (or IMAGE is missing); see "Docker test images" in AGENTS.md
#   -j JOBS    run up to JOBS test files at once, across all shells (default: the number
#              of CPUs, or $TEST_JOBS; 1 with -b so benchmarks run alone).  Results are
#              still printed in order, as soon as each file and the ones before it finish
#   -p SCALE   multiply every performance budget by SCALE (default 1, or
#              $TEST_PERF_SCALE): 4 on a slow machine, 0 skips performance tests
#   -P         do not run the performance tests (test_perf*) at all; they are reported as
#              skipped (faster than -p 0, which still runs each test's setup)
#   -T SECONDS the time limit of one job, a test file in one shell (default 900, or
#              $TEST_JOB_TIMEOUT; 0: none).  A job over it is stopped (TERM, then KILL 2 s later,
#              with every process under it) and reported as a test file that did not run to
#              completion, naming the test that was running, so a test that hangs (a FIFO open that
#              never returns) cannot hold up the run forever.  The slowest files take a few minutes
#              on a busy host (cmd.curl about 6)
#   -L MAX     the host is busy when its 1-minute load average is above MAX (default: half the
#              CPUs, or $TEST_BUSY_LOAD; "off": never).  The load is read once, before any test
#              starts (the run's own work would count afterwards).  On a busy host the performance
#              tests and the tests that call skip_if_busy (their result depends on time) are
#              reported as skipped, with the load: on a machine doing other work their failure
#              would be expected and would say nothing about the code
#   -v        list every test, not just failures, with measured performance
#   -x         also list expected failures (xfail) and skips with their reasons
#   -l         list the test files that would run, then exit
#   -o         first stop the test processes an earlier run left behind (test/orphans.sh -k), and
#              do not run when one cannot be stopped.  Only when nothing else is testing: another
#              agent's harness started without run.sh, or a run of yours still wanted, would be
#              stopped too.  Without -o, run.sh touches no process but its own
#
# Every run (not -l) also writes a log, test/logs/YYYYMMDD-HHMMSS-PID.log, whatever the options:
# how it was run (command line, start time, host, its load, git commit, shells, jobs, files), each job's start
# and end as it happens, and every result with its detail as -v -x would show it, then the summary,
# the end time and the exit status.  A job's "start" line names its output file, which grows test by
# test while it runs ("@@ RUN name" marks the test in progress), so a run that seems stuck can be
# looked at instead of guessed at; an earlier run's results can be read instead of running it again.
# Logs older than 24 hours are removed when a run starts.
#
# Tests live in test/unit/<library>/[<package>/...]<function>.test.sh, benchmarks in test/bench;
# see "Testing" in AGENTS.md.
# Exit status: 0 when nothing failed (expected failures do not count), 1 otherwise.
# Written for bash 3.2+ so it runs under the system bash.

ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 1
cd "$ROOT" || exit 1
T0=$SECONDS ARGV="" ORIG_ARGS=("$@")   # ORIG_ARGS: the command line again inside a container (-d)
[ $# -gt 0 ] && ARGV=$(printf ' %q' "$@")   # the command line, for the log

VERBOSE=0 SHOWX=0 LIST=0 BENCH=0 ORPHANS=0 DEPRECATED=0 WANT_SHELLS="" DOCKER_IMAGE="" EXCLUDE=()
PERF_SCALE=${TEST_PERF_SCALE:-1} NO_PERF=0 JOBS=${TEST_JOBS:-} BUSY_MAX=${TEST_BUSY_LOAD:-}
JOB_TIMEOUT=${TEST_JOB_TIMEOUT:-900}
# Options may come before or after the selectors (test/run.sh crypto -X crypto.x509): getopts stops at
# the first selector, so each one is set aside and getopts starts again on what follows.  After `--`
# everything is a selector.
SELECTORS=()
while [ $# -gt 0 ]; do
  OPTIND=1
  while getopts "s:d:j:p:PL:T:bvxloDX:h" opt; do
    case $opt in
        s) WANT_SHELLS=$OPTARG ;;
        d) DOCKER_IMAGE=$OPTARG ;;
        X) EXCLUDE+=("$OPTARG") ;;
        j) JOBS=$OPTARG ;;
        p) PERF_SCALE=$OPTARG ;;
        P) NO_PERF=1 ;;
        L) BUSY_MAX=$OPTARG ;;
        T) JOB_TIMEOUT=$OPTARG ;;
        b) BENCH=1 VERBOSE=1 ;;
        v) VERBOSE=1 ;;
        x) SHOWX=1 ;;
        l) LIST=1 ;;
        o) ORPHANS=1 ;;
        D) DEPRECATED=1 ;;
        *) sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
    esac
  done
  shift $((OPTIND - 1))
  case ${1-} in
    --) shift; SELECTORS+=("$@"); break ;;
    '') [ $# -eq 0 ] && break; SELECTORS+=("$1"); shift ;;
    *) SELECTORS+=("$1"); shift ;;
  esac
done
set -- ${SELECTORS[@]+"${SELECTORS[@]}"}
case $PERF_SCALE in
    ''|*[!0-9.]*|*.*.*) echo "-p: SCALE must be a number, got '$PERF_SCALE'" >&2; exit 2 ;;
esac
if [ -z "$JOBS" ]; then
    if [ "$BENCH" -eq 1 ]; then JOBS=1; else
        JOBS=$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || nproc 2>/dev/null || echo 1)
    fi
fi
case $JOBS in
    ''|*[!0-9]*|0) echo "-j: JOBS must be a positive integer, got '$JOBS'" >&2; exit 2 ;;
esac
case $JOB_TIMEOUT in
    ''|*[!0-9]*) echo "-T: SECONDS must be a whole number (0: no limit), got '$JOB_TIMEOUT'" >&2; exit 2 ;;
esac
NCPU=$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || nproc 2>/dev/null || echo 1)
[ -n "$BUSY_MAX" ] || BUSY_MAX=$(awk -v n="$NCPU" 'BEGIN { print n / 2 }')
case $BUSY_MAX in
    off) ;;
    ''|*[!0-9.]*|*.*.*) echo "-L: MAX must be a number or 'off', got '$BUSY_MAX'" >&2; exit 2 ;;
esac

# host_load: the 1, 5 and 15 minute load averages, space separated (empty when they cannot be read)
host_load() {
    __la=$(sysctl -n vm.loadavg 2>/dev/null)                       # macOS, BSD: "{ 0.91 1.66 2.90 }"
    [ -z "$__la" ] && [ -r /proc/loadavg ] && __la=$(cat /proc/loadavg)   # Linux
    [ -z "$__la" ] && __la=$(uptime 2>/dev/null | sed 's/.*load average[s]*: *//')
    printf '%s\n' "$__la" | tr -d '{},' | awk 'NF >= 3 { print $1, $2, $3 }'
}

if [ -t 1 ]; then
    RED=$'\033[31m' GREEN=$'\033[32m' YELLOW=$'\033[33m' DIM=$'\033[2m' OFF=$'\033[0m'
else
    RED= GREEN= YELLOW= DIM= OFF=
fi

# ---- which test files ------------------------------------------------------
# unit_files DIR: every test file under DIR, at any depth, sorted, in UNIT_FILES
unit_files() {
    local f
    UNIT_FILES=()
    while IFS= read -r f; do UNIT_FILES+=("$f"); done < <(find "$1" -name '*.test.sh' -type f | LC_ALL=C sort)
}

# select_files SELECTOR: the files it names, in MATCHED (status 1 when there are none)
select_files() {
    local sel=$1 path f
    local -a matches
    MATCHED=()
    if [ "$BENCH" -eq 1 ]; then
        case $sel in */*) matches=("$sel") ;; *) matches=("test/bench/$sel.bench.sh") ;; esac
    else
        # dots are directories, as in lib/: net.http.url.parse is test/unit/net/http/url/parse.test.sh,
        # and a directory (net.http) selects every test file under it, at any depth
        path=test/unit/${sel//.//}
        if [ -d "$path" ]; then
            unit_files "$path"; matches=("${UNIT_FILES[@]}")
        else
            matches=("$path.test.sh")
        fi
    fi
    for f in "${matches[@]}"; do [ -f "$f" ] && MATCHED+=("$f"); done
    [ "${#MATCHED[@]}" -gt 0 ]
}

FILES=()
if [ $# -eq 0 ]; then
    if [ "$BENCH" -eq 1 ]; then
        for f in test/bench/*.bench.sh; do [ -f "$f" ] && FILES+=("$f"); done
    else
        unit_files test/unit; FILES=("${UNIT_FILES[@]}")
    fi
else
    for sel in "$@"; do
        if ! select_files "$sel"; then
            if [ "$BENCH" -eq 1 ]; then echo "no benchmark for '$sel' (test/bench/$sel.bench.sh)" >&2
            else echo "no tests match '$sel'" >&2; fi
            exit 2
        fi
        FILES+=("${MATCHED[@]}")
    done
fi

# ---- deprecated libraries (-D) ---------------------------------------------
# A library retired to lib/deprecated/<path> keeps its tests at test/unit/<path>; they run only with -D.
# Which paths are deprecated follows the loader's fallback: <path> is deprecated when
# lib/deprecated/<path> exists and lib/<path> (or a shell variant, lib/<path>.<shell>) does not.  So
# nothing here names a library: retiring another one needs no change to this file.
# deprecated_roots: the shallowest deprecated paths (math data/float), space separated, in DEPRECATED_ROOTS
deprecated_roots() {
    local p r f under
    DEPRECATED_ROOTS=" "
    # sorted, so a parent (data, data/float) is seen before what is under it
    while IFS= read -r p; do
        p=${p#lib/deprecated/}
        case ${p##*/} in *.md) continue ;; ?*.*) p=${p%.*} ;; esac   # DESIGN.md; name.bash is name
        under=0
        for r in $DEPRECATED_ROOTS; do
            case $p in "$r"|"$r"/*) under=1; break ;; esac
        done
        [ "$under" -eq 1 ] && continue
        for f in "lib/$p" "lib/$p".*; do [ -e "$f" ] && continue 2; done   # still live under lib/
        DEPRECATED_ROOTS="$DEPRECATED_ROOTS$p "
    done < <(find lib/deprecated -mindepth 1 2>/dev/null | LC_ALL=C sort)
}
# is_deprecated FILE: status 0 when test FILE (test/unit/...) belongs to a deprecated library
is_deprecated() {
    local p=${1#test/unit/} r
    p=${p%.test.sh}
    for r in $DEPRECATED_ROOTS; do
        case $p in "$r"|"$r"/*) return 0 ;; esac
    done
    return 1
}

DEPRECATED_OUT=0 DEPRECATED_ROOTS=" "
if [ "$BENCH" -eq 0 ] && [ "$DEPRECATED" -eq 0 ]; then
    deprecated_roots
    if [ "$DEPRECATED_ROOTS" != " " ]; then
        KEEP=()
        for f in "${FILES[@]}"; do
            if is_deprecated "$f"; then DEPRECATED_OUT=$((DEPRECATED_OUT + 1)); else KEEP+=("$f"); fi
        done
        FILES=("${KEEP[@]}")
    fi
    if [ "${#FILES[@]}" -eq 0 ] && [ "$DEPRECATED_OUT" -gt 0 ]; then
        echo "only tests of deprecated libraries (lib/deprecated:${DEPRECATED_ROOTS% }) match; run with -D to include them" >&2
        exit 2
    fi
    #[ "$DEPRECATED_OUT" -gt 0 ] &&
    #    echo "${DIM}left out $DEPRECATED_OUT test files of deprecated libraries (lib/deprecated:${DEPRECATED_ROOTS% }); -D runs them${OFF}" >&2
fi

# -X: drop what each excluded selector matches
if [ "${#EXCLUDE[@]}" -gt 0 ]; then
    DROP=" "
    for sel in "${EXCLUDE[@]}"; do
        select_files "$sel" || { echo "-X: no tests match '$sel'" >&2; exit 2; }
        for f in "${MATCHED[@]}"; do DROP="$DROP$f "; done
    done
    KEEP=()
    for f in "${FILES[@]}"; do
        case $DROP in *" $f "*) ;; *) KEEP+=("$f") ;; esac
    done
    FILES=("${KEEP[@]}")
fi

if [ "$LIST" -eq 1 ]; then printf '%s\n' "${FILES[@]}"; exit 0; fi
[ "${#FILES[@]}" -gt 0 ] || { echo "no test files found" >&2; exit 2; }

# git_note: "commit (branch), N changed files" for the log; empty when git cannot say
git_note() {
    __g=$(git rev-parse --short HEAD 2>/dev/null) && [ -n "$__g" ] || return 0
    printf '%s (%s), %s changed files\n' "$__g" "$(git rev-parse --abbrev-ref HEAD 2>/dev/null)" \
        "$(git status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
}

# ---- in a docker container (-d) --------------------------------------------
# run.sh starts itself again in a container of IMAGE, with the same command line; TEST_DOCKER_IMAGE
# tells that run it is the one inside.  The tree is mounted at the same path, so paths in the log and
# in messages are this host's.  It runs as this user, not root: as root, tests of unreadable or
# unwritable files would pass when they should fail, and on a Linux host the logs would belong to root;
# that user has no home in the image, so HOME is /tmp.  --init reaps what the tests leave behind, and
# --rm takes the container, and anything still running in it, away with the run.  A container whose
# docker client was killed can be found by its label (docker ps --filter label=shlibs.test.run).
# Read here and passed in: the load (in the container it would be the docker VM's, not this host's),
# the -L limit (from this host's CPUs), the git commit (the image may have no git), and this pid, for
# the log's name (in the container run.sh's pid is the same small number every time).
# test/docker/IMAGE, when there is one, is IMAGE's Dockerfile.  The image carries a label,
# shlibs.test.dockerfile, naming the Dockerfile it was built from (cksum's CRC and length) and the
# uid:gid it was built for (USER_UID/USER_GID: the Dockerfile makes that user); when the label differs
# from the file as it is now and this user, or there is no such image, the image is built again first,
# with test/docker as the build context and test/src (source tarballs) as the named context "src".
if [ -n "$DOCKER_IMAGE" ] && [ "${TEST_DOCKER_IMAGE-}" != "$DOCKER_IMAGE" ]; then
    command -v docker >/dev/null 2>&1 || { echo "-d: docker not found" >&2; exit 2; }
    DOCKERFILE=test/docker/$DOCKER_IMAGE
    if [ -f "$DOCKERFILE" ]; then
        __want="$(cksum <"$DOCKERFILE" | tr ' ' -) $(id -u):$(id -g)"
        __have=$(docker image inspect -f '{{ index .Config.Labels "shlibs.test.dockerfile" }}' \
            "$DOCKER_IMAGE" 2>/dev/null)
        if [ "$__have" != "$__want" ]; then
            echo "-d: building $DOCKER_IMAGE from $DOCKERFILE" >&2
            docker build --label "shlibs.test.dockerfile=$__want" \
                --build-arg USER_UID="$(id -u)" --build-arg USER_GID="$(id -g)" \
                --build-context src=test/src \
                -t "$DOCKER_IMAGE" -f "$DOCKERFILE" test/docker >&2 ||
                { echo "-d: building $DOCKER_IMAGE from $DOCKERFILE failed" >&2; exit 2; }
        fi
    fi
    TTY=(); [ -t 0 ] && [ -t 1 ] && TTY=(-i -t)
    exec docker run --rm --init ${TTY[@]+"${TTY[@]}"} --label "shlibs.test.run=$$" \
        --user "$(id -u):$(id -g)" -e HOME=/tmp \
        -e TEST_DOCKER_IMAGE="$DOCKER_IMAGE" -e TEST_DOCKER_PID=$$ -e TEST_DOCKER_LOAD="$(host_load)" \
        -e TEST_BUSY_LOAD="$BUSY_MAX" -e TEST_DOCKER_GIT="$(git_note)" \
        -e TEST_JOBS -e TEST_PERF_SCALE -e TEST_JOB_TIMEOUT \
        -v "$ROOT:$ROOT" -w "$ROOT" "$DOCKER_IMAGE" bash test/run.sh ${ORIG_ARGS[@]+"${ORIG_ARGS[@]}"}
fi

# ---- which shells ----------------------------------------------------------
# A line may end with skip=SELECTOR,...: the libraries or modules that shell does not run yet (the
# harness reports each of their test files as one skipped entry; TEST_SHELL_SKIP).
CONF_NAMES=() CONF_CMDS=() CONF_SKIPS=()
while read -r name cmd _rest; do
    case $name in ''|'#'*) continue ;; esac
    _skip=
    case " ${_rest%%#*}" in *" skip="*) _skip=${_rest#*skip=}; _skip=${_skip%%[[:space:]#]*} ;; esac
    CONF_NAMES+=("$name") CONF_CMDS+=("$cmd") CONF_SKIPS+=("$_skip")
done < test/shells.conf
SHELL_NAMES=() SHELL_CMDS=() SHELL_SKIPS=()
# add_shell NAME CMD SKIP: use CMD as shell NAME, when it is there
add_shell() {
    if command -v "$2" >/dev/null 2>&1; then
        SHELL_NAMES+=("$1"); SHELL_CMDS+=("$(command -v "$2")"); SHELL_SKIPS+=("$3")
    else
        echo "${DIM}skipping $1: $2 not found${OFF}"
    fi
}
if [ -z "$DOCKER_IMAGE" ]; then
    for j in "${!CONF_NAMES[@]}"; do
        if [ -n "$WANT_SHELLS" ]; then
            case " $WANT_SHELLS " in *" ${CONF_NAMES[$j]} "*) ;; *) continue ;; esac
        fi
        add_shell "${CONF_NAMES[$j]}" "${CONF_CMDS[$j]}" "${CONF_SKIPS[$j]}"
    done
else
    # in a container (-d) the interpreters in test/shells.conf are this host's: each name is the
    # command, on the image's PATH
    for name in ${WANT_SHELLS:-${CONF_NAMES[*]}}; do
        _skip=
        for j in "${!CONF_NAMES[@]}"; do [ "${CONF_NAMES[$j]}" = "$name" ] && _skip=${CONF_SKIPS[$j]}; done
        add_shell "$name" "$name" "$_skip"
    done
fi
[ "${#SHELL_NAMES[@]}" -gt 0 ] || { echo "no shells available" >&2; exit 2; }

# ---- log -------------------------------------------------------------------
# test/logs/YYYYMMDD-HHMMSS-PID.log (see the top of this file); logs older than 24 hours go first.
LOGDIR=$ROOT/test/logs
mkdir -p "$LOGDIR" || exit 1
find "$LOGDIR" -type f -name '*.log' -mmin +1440 -exec rm -f {} + 2>/dev/null
LOG=$LOGDIR/$(date +%Y%m%d-%H%M%S)-${TEST_DOCKER_PID:-$$}.log
FINISHED=0

# ---- is the host busy (-L) -------------------------------------------------
# Read once, before any job starts: afterwards the run's own work is in the load.  The 1-minute
# average trails: the work of a run that has just ended still counts for a minute or so.
if [ -n "$DOCKER_IMAGE" ]; then LOAD_START=${TEST_DOCKER_LOAD-}; else LOAD_START=$(host_load); fi
HOST_BUSY=""
LOAD1=${LOAD_START%% *}
if [ "$BUSY_MAX" = off ]; then
    BUSY_NOTE="busy check off (-L off)"
elif [ -z "$LOAD1" ]; then
    BUSY_NOTE="load average not readable: not checked"
elif awk -v l="$LOAD1" -v m="$BUSY_MAX" 'BEGIN { exit !(l > m) }'; then
    HOST_BUSY="load $LOAD1 on $NCPU CPUs, above $BUSY_MAX"
    BUSY_NOTE="busy: $HOST_BUSY; performance and time-dependent tests skipped"
else
    BUSY_NOTE="not busy (limit $BUSY_MAX)"
fi
log() { printf '%s\n' "$*" >> "$LOG"; }
at() { printf '[+%ss]' $((SECONDS - T0)); }   # time since the run started
{
    echo "# test/run.sh log"
    echo "command:   test/run.sh$ARGV"
    echo "started:   $(date '+%Y-%m-%d %H:%M:%S %z')"
    echo "pid:       $$"
    echo "host:      $(uname -srm 2>/dev/null), $NCPU CPUs"
    [ -n "$DOCKER_IMAGE" ] &&
        echo "docker:    $DOCKER_IMAGE (-d), started by pid ${TEST_DOCKER_PID:-?} on the host; load and -L limit are the host's"
    echo "load:      ${LOAD_START:-?} (1, 5, 15 min) at the start: $BUSY_NOTE"
    echo "root:      $ROOT"
    rev=$(git_note); [ -n "$rev" ] || rev=${TEST_DOCKER_GIT-}
    [ -n "$rev" ] && echo "git:       $rev"
    if [ "$BENCH" -eq 1 ]; then echo "mode:      benchmarks"; else echo "mode:      unit tests"; fi
    printf 'shells:   '; for j in "${!SHELL_NAMES[@]}"; do printf ' %s=%s' "${SHELL_NAMES[$j]}" "${SHELL_CMDS[$j]}"; done; echo
    echo "jobs:      $JOBS    perf scale: $PERF_SCALE    perf tests off (-P): $NO_PERF    -v: $VERBOSE  -x: $SHOWX  -o: $ORPHANS    job time limit (-T): ${JOB_TIMEOUT}s"
    echo "selectors: ${*:-(everything)}"
    [ "${#EXCLUDE[@]}" -gt 0 ] && echo "excluded:  ${EXCLUDE[*]}"
    if [ "$DEPRECATED" -eq 1 ]; then echo "deprecated: included (-D)"
    elif [ "$DEPRECATED_OUT" -gt 0 ]; then echo "deprecated: $DEPRECATED_OUT files left out (lib/deprecated:${DEPRECATED_ROOTS% }; -D runs them)"; fi
    echo "files:     ${#FILES[@]}"
    printf '  %s\n' "${FILES[@]}"
} > "$LOG" || exit 1
echo "${DIM}log: ${LOG#$ROOT/}${OFF}"
[ -n "$HOST_BUSY" ] &&
    echo "${YELLOW}host busy ($HOST_BUSY): performance and time-dependent tests are skipped (-L to change)${OFF}"

# ---- orphans of earlier runs (-o) ------------------------------------------
# Servers, harnesses and connection helpers that an earlier run left behind (a test that exited or
# crashed before its teardown, a run that was killed) hold ports and pile up.  Stopping them is a
# deliberate step, never automatic: other runs (other agents) may be testing at the same time.
# What it found and did goes into this run's log too (orphans.sh keeps its own log of the details).
if [ "$ORPHANS" -eq 1 ]; then
    orph=$("$ROOT/test/orphans.sh" -k -q 2>&1); orc=$?
    [ -n "$orph" ] && printf '%s\n' "$orph" >&2
    log "orphans:   ${orph:-none (test/orphans.sh -k)}"
    [ "$orc" -eq 0 ] || { log "not run: orphan test processes could not be stopped (-o)"; echo "test/run.sh: orphan test processes could not be stopped; not running" >&2; exit 2; }
fi

# ---- run -------------------------------------------------------------------
TMP=$(mktemp -d "${TMPDIR:-/tmp}/shlibs-run.XXXXXX") || exit 1
log "work dir:  $TMP  (job K writes K.out while it runs; removed when the run ends)"
log ""
log "== jobs and results =="
# descendants PID...: every process below the PIDs (children, their children, ...), from one ps
descendants() {
    ps -A -o pid= -o ppid= 2>/dev/null | awk -v roots="$*" '
        { kids[$2] = kids[$2] " " $1 }
        END {
            n = split(roots, q, " ")
            for (i = 1; i <= n; i++) {
                m = split(kids[q[i]], c, " ")
                for (j = 1; j <= m; j++) { q[++n] = c[j]; printf "%s ", c[j] }
            }
        }'
}
# stop_pids PID...: TERM, then KILL 2 s later those still there (a teardown that hangs, a child that
# ignores TERM).
stop_pids() {
    [ $# -gt 0 ] || return 0
    kill -TERM "$@" 2>/dev/null
    __sp_i=0
    while [ "$__sp_i" -lt 20 ]; do
        __sp_left=
        for __sp_p in "$@"; do
            kill -0 "$__sp_p" 2>/dev/null || continue
            case $(ps -o stat= -p "$__sp_p" 2>/dev/null) in Z*|'') ;; *) __sp_left=1 ;; esac   # a zombie has exited
        done
        [ -n "$__sp_left" ] || return 0
        sleep 0.1; __sp_i=$((__sp_i + 1))
    done
    kill -KILL "$@" 2>/dev/null
    return 0
}
# Stopping the run stops every job's whole tree: a job is a subshell that runs the harness, which runs
# each test in a subshell of its own.  Signalling the jobs alone (kill $(jobs -p)) reached neither: a
# harness waiting on a test that was stuck (a FIFO open that never returned) was left running, with
# its test, for good.
trap '[ "$FINISHED" = 1 ] || log "$(at) == stopped before it finished: $(date "+%Y-%m-%d %H:%M:%S %z") =="
      __jp=$(jobs -p); [ -z "$__jp" ] || stop_pids $__jp $(descendants $__jp); rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM
TOTAL_FAIL=0
SUMMARY=()

# ---- job pool --------------------------------------------------------------
# Every (shell, file) pair is a job, numbered k = shell * NFILES + file, so the jobs are in
# the order results are printed.  Up to JOBS run at once; each writes $TMP/k.out and
# $TMP/k.err, then its number to the fifo on fd 3.  collect K reads finished numbers off the
# fifo (starting new jobs as slots free up) until job K is done.  Written for bash 3.2: no
# wait -n, so completions come through the fifo.
NFILES=${#FILES[@]}
NJOBS=$((NFILES * ${#SHELL_NAMES[@]}))
mkfifo "$TMP/done" || exit 1
exec 3<>"$TMP/done"
NEXT=0 RUNNING=0 DONE=() JSTART=() JPID=() STOPPED=()
# job_name K: "shell label" of job K, for the log
job_name() { printf '%s %s' "${SHELL_NAMES[$(($1 / NFILES))]}" "$(file_label "${FILES[$(($1 % NFILES))]}")"; }
file_label() {
    __l=${1#test/unit/}; __l=${__l#test/}; __l=${__l%.test.sh}; __l=${__l%.bench.sh}
    printf '%s' "${__l//\//.}"
}
# run_file SHELL_INDEX FILE OUT ERR [ONLY]: run one test file through the harness (ONLY: just
# these tests, space separated)
run_file() {

    # Leave this here commented
    # echo TEST_SHELL=${SHELL_NAMES[$1]} TEST_SHELL_CMD=${SHELL_CMDS[$1]} TEST_SHELL_SKIP=${SHELL_SKIPS[$1]} \
    #    TEST_PERF_SCALE=$PERF_SCALE TEST_NO_PERF=$NO_PERF TEST_HOST_BUSY=$HOST_BUSY TEST_ONLY=${5:-} "${SHELL_CMDS[$1]}" test/framework/harness.sh "$ROOT/$2" STDOUT "$3" STDERR "$4" 


    TEST_SHELL=${SHELL_NAMES[$1]} TEST_SHELL_CMD=${SHELL_CMDS[$1]} TEST_SHELL_SKIP=${SHELL_SKIPS[$1]} \
        TEST_PERF_SCALE=$PERF_SCALE TEST_NO_PERF=$NO_PERF TEST_HOST_BUSY=$HOST_BUSY TEST_ONLY=${5:-} "${SHELL_CMDS[$1]}" test/framework/harness.sh "$ROOT/$2" \
        > "$3" 2> "$4" < /dev/null 3>&-
}
launch() {
    __k=$NEXT
    NEXT=$((NEXT + 1)) RUNNING=$((RUNNING + 1))
    JSTART[$__k]=$SECONDS
    { run_file $((__k / NFILES)) "${FILES[$((__k % NFILES))]}" "$TMP/$__k.out" "$TMP/$__k.err"
      echo "$__k" >&3; } &
    JPID[$__k]=$!
    log "$(at) start job $__k: $(job_name "$__k")  (pid $!, output $TMP/$__k.out)"
}
# reap: wait for one running job to finish.  With a time limit (-T) the wait is in 5 s steps, and a
# job over the limit is stopped between them: everything under its subshell (the harness and what it
# runs), not the subshell, which then reports the job done as usual.
reap() {
    while :; do
        if [ "$JOB_TIMEOUT" -eq 0 ]; then
            read -r __d <&3 && break
        else
            __r0=$SECONDS
            read -r -t 5 __d <&3 && break
            __rc=$?
            # a time-out: a status above 128 in bash 4+, 1 after the 5 s in bash 3.2 (fd 3 is open
            # for writing here too, so it never reaches its end)
            if [ "$__rc" -gt 128 ] || [ $((SECONDS - __r0)) -ge 4 ]; then stop_overdue; continue; fi
        fi
        echo "test/run.sh: lost track of running jobs" >&2; exit 1
    done
    DONE[$__d]=1 RUNNING=$((RUNNING - 1))
    log "$(at) done  job $__d: $(job_name "$__d")  ($((SECONDS - ${JSTART[$__d]:-$T0}))s)"
}
stop_overdue() {
    __so_k=0
    while [ "$__so_k" -lt "$NEXT" ]; do
        if [ -z "${DONE[$__so_k]}" ] && [ -z "${STOPPED[$__so_k]}" ] &&
           [ $((SECONDS - ${JSTART[$__so_k]})) -ge "$JOB_TIMEOUT" ]; then
            STOPPED[$__so_k]=1
            log "$(at) time limit: job $__so_k: $(job_name "$__so_k") ran over ${JOB_TIMEOUT}s (-T), stopping it"
            stop_pids $(descendants "${JPID[$__so_k]}")
            printf 'test/run.sh: stopped after the %ss time limit (-T)\n' "$JOB_TIMEOUT" >> "$TMP/$__so_k.err"
        fi
        __so_k=$((__so_k + 1))
    done
}
fill() { while [ "$RUNNING" -lt "$JOBS" ] && [ "$NEXT" -lt "$NJOBS" ]; do launch; done; }
collect() { while [ -z "${DONE[$1]}" ]; do reap; fill; done; }   # until job $1 is done
drain() { while [ "$RUNNING" -gt 0 ]; do reap; done; }           # until nothing runs
fill

i=0
while [ "$i" -lt "${#SHELL_NAMES[@]}" ]; do
    sname=${SHELL_NAMES[$i]} scmd=${SHELL_CMDS[$i]}
    i=$((i + 1))
    pass=0 fail=0 xfail=0 xpass=0 skip=0 version=""
    : > "$TMP/xlist"
    header_done=0 logheader_done=0
    # header: print "== shell (version) ==" once, before this shell's first result line.  The
    # version comes from the first test file's @@ INFO line, so results are printed as each file
    # finishes rather than after the whole shell.
    header() {
        [ "$header_done" -eq 1 ] && return 0
        header_done=1
        echo
        echo "== $sname ($version) =="
    }
    logheader() {   # the same for the log, which gets every result
        [ "$logheader_done" -eq 1 ] && return 0
        logheader_done=1
        log ""; log "== $sname ($version) =="
    }

    # flush: count and print the result collected in status/name/detail
    flush() {
        [ -n "$status" ] || return 0
        logheader
        if [ "$rerunning" -eq 1 ]; then
            detail="$detail  (rerun alone: it failed while other test files ran in parallel)"$'\n'
        elif [ "$status" = FAIL ] && [ "$JOBS" -gt 1 ]; then
            case $name in test_perf*)
                printf '  FAIL  %s %s  (failed in parallel: rerun alone, result below)\n%s' "$label" "$name" "$detail" >> "$LOG"
                RERUN="$RERUN $name"; status=""; return 0 ;;
            esac
        fi
        printf '  %-5s %s %s\n%s' "$status" "$label" "$name" "$detail" >> "$LOG"
        case $status in
            PASS)  pass=$((pass + 1)); [ "$VERBOSE" -eq 1 ] && { header; echo "  ${GREEN}PASS${OFF}  $label $name"; printf '%s' "$detail"; } ;;
            FAIL)  fail=$((fail + 1)); header; echo "${RED}FAIL${OFF} $label $name"; printf '%s' "$detail" ;;
            XFAIL) xfail=$((xfail + 1)); [ "$VERBOSE" -eq 1 ] && { header; echo "  ${YELLOW}XFAIL${OFF} $label $name"; }
                   printf 'XFAIL %s %s\n%s' "$label" "$name" "$detail" >> "$TMP/xlist" ;;
            XPASS) xpass=$((xpass + 1)); [ "$VERBOSE" -eq 1 ] && { header; echo "  ${YELLOW}XPASS${OFF} $label $name"; }
                   printf 'XPASS %s %s (passes now, remove xfail_on)\n%s' "$label" "$name" "$detail" >> "$TMP/xlist" ;;
            SKIP)  skip=$((skip + 1)); [ "$VERBOSE" -eq 1 ] && { header; echo "  ${DIM}SKIP${OFF}  $label $name"; }
                   printf 'SKIP  %s %s\n%s' "$label" "$name" "$detail" >> "$TMP/xlist" ;;
        esac
        status=""
    }
    # report: count and print the results of one test file, $TMP/out and $TMP/err
    report() {
        status="" name="" detail="" lastrun=""
        while IFS= read -r line; do
            case $line in
                '@@ INFO '*) [ -z "$version" ] && version=${line#@@ INFO } ;;
                '@@ RUN '*)  flush; lastrun=${line#@@ RUN } ;;
                '@@ END')    flush ;;
                '@@ '*)      flush; rest=${line#@@ }; status=${rest%% *}; name=${rest#* }; detail="" ;;
                *)           [ -n "$status" ] && detail="$detail$line"$'\n' ;;
            esac
        done < "$TMP/out"
        flush

        if ! grep -q '^@@ END' "$TMP/out"; then
            fail=$((fail + 1))
            header
            echo "${RED}FAIL${OFF} $label  (test file did not run to completion${lastrun:+; last test started: $lastrun})"
            head -n 6 "$TMP/err" | sed 's/^/    /'
            grep -v '^@@' "$TMP/out" | head -n 4 | sed 's/^/    /'
            logheader
            log "  FAIL  $label  (test file did not run to completion${lastrun:+; last test started: $lastrun})"
        fi
        if [ -s "$TMP/err" ]; then
            logheader
            log "  -- stderr of $label (first 40 lines) --"
            head -n 40 "$TMP/err" | sed 's/^/    /' >> "$LOG"
        fi
    }

    fidx=0
    for file in "${FILES[@]}"; do
        label=$(file_label "$file")
        k=$(( (i - 1) * NFILES + fidx )); fidx=$((fidx + 1))
        collect "$k"
        mv -f "$TMP/$k.out" "$TMP/out"; mv -f "$TMP/$k.err" "$TMP/err"

        # A performance test that fails while other files run in parallel is not counted yet: it
        # is rerun with nothing else running, and that result is the one reported.
        RERUN="" rerunning=0
        report
        if [ -n "$RERUN" ]; then
            drain
            rerunning=1
            log "$(at) rerun alone: $sname $label:$RERUN"
            run_file $((i - 1)) "$file" "$TMP/out" "$TMP/err" "${RERUN# }"
            report
            fill
        fi
    done

    header   # a shell with no result lines (no -v, nothing failed) still gets its header
    logheader   # (the log already has every result, expected failures and skips included)
    if [ "$SHOWX" -eq 1 ] && [ -s "$TMP/xlist" ]; then
        echo "${DIM}-- expected failures, unexpected passes and skips --${OFF}"
        cat "$TMP/xlist"
    fi
    line="$sname: $pass passed, $fail failed"
    [ "$xfail" -gt 0 ] && line="$line, $xfail expected failures"
    [ "$xpass" -gt 0 ] && line="$line, $xpass unexpected passes"
    [ "$skip"  -gt 0 ] && line="$line, $skip skipped"
    SUMMARY+=("$line")
    TOTAL_FAIL=$((TOTAL_FAIL + fail))
done

echo
echo "== summary =="
for l in "${SUMMARY[@]}"; do echo "$l"; done
[ "$SHOWX" -eq 0 ] && echo "${DIM}(run with -x to list expected failures and skips)${OFF}"
[ "$TOTAL_FAIL" -eq 0 ]; rc=$?
log ""; log "== summary =="
for l in "${SUMMARY[@]}"; do log "$l"; done
log "load:      $(host_load) (1, 5, 15 min) at the end, this run's own work included"
log "finished: $(date '+%Y-%m-%d %H:%M:%S %z') after $((SECONDS - T0))s, exit status $rc"
FINISHED=1
exit "$rc"
