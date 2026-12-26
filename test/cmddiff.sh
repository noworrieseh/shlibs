#!/usr/bin/env bash
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Differential check of lib/cmd against the real commands.
#
#   test/cmddiff.sh [-f bsd|gnu] [-s SHELL] [-q] [-n] [CMD...]
#
#   -f FLAVOR  which real tools cmd.cat, cmd.head, ... are compared with (default: this system's, bsd on macOS
#              and the BSDs, gnu elsewhere).  gnu on macOS uses the homebrew coreutils under their g prefix
#              (gcat, ghead, gstat, ...); a command is skipped when no tool of the flavor is found.  The flavor
#              is forced in cmd.* through __SHLIBS_CMD_FLAVOR.  gnustat is always compared with a GNU stat and
#              bsdstat with the BSD stat, whatever the flavor.
#   -s SHELL   the interpreter that runs cmd.* (default bash); the harness itself always runs in bash
#   -q         print only the summary line of each command
#   -n         exit 0 even when there are differences (a report, not a gate)
#   CMD        cat head tail wc grep md5sum mktemp touch stat gnustat bsdstat (default: all with cases)
#
# A case is one line of test/diff/CMD.cases: the arguments, in shell quoting, run in a fresh copy of the
# fixtures (mkfix below), once by cmd.CMD and once by the real command.  A leading <FILE redirects stdin from
# FILE (it is /dev/null otherwise).  A line `#norm SED-E-EXPRESSION` applies that expression to both outputs
# from then on (for random names).  The lines after `#gnu` (or `#bsd`) run only in that flavor, until `#all`.  The lines
# after `#msg` are compared without the wording of stderr (a usage error is docopt's message, the real command's is its
# own usage text: same status, same effect), until `#exact`.
# Compared: stdout, stderr (the `cmd.NAME:` or `gNAME:` prefix is dropped),
# the exit status and the directory listing afterwards.  Cases that agree print nothing; a DIFF shows both
# sides.  Each side has a time limit.

ROOT=$(cd "$(dirname "$0")/.." && pwd)
flavor=
sh_bin=bash
quiet=
report=
while getopts f:s:qn o; do
    case $o in f) flavor=$OPTARG ;; s) sh_bin=$OPTARG ;; q) quiet=1 ;; n) report=1 ;; *) exit 2 ;; esac
done
shift $((OPTIND - 1))

if [ -z "$flavor" ]; then
    case $(uname -s) in Darwin|*BSD) flavor=bsd ;; *) flavor=gnu ;; esac
fi
case $flavor in bsd|gnu) ;; *) echo "cmddiff: bad flavor: $flavor" >&2; exit 2 ;; esac

tmo=
for c in gtimeout timeout; do command -v "$c" >/dev/null 2>&1 && { tmo=$c; break; }; done
[ -n "$tmo" ] || echo 'cmddiff: no timeout command found; a case that hangs will hang the run' >&2
limit() { if [ -n "$tmo" ]; then "$tmo" 10 "$@"; else "$@"; fi; }

T=$(mktemp -d "${TMPDIR:-/tmp}/cmddiff.XXXXXX") || exit 2
trap 'rm -rf "$T"' EXIT
W=$T/w

# the fixtures every case starts from
mkfix() {
    rm -rf "$W"; mkdir -p "$W" || return 1
    (
        cd "$W" || exit 1
        printf 'one\ntwo\nthree\nfour\nfive\n' >f1
        printf 'a b\nc\n' >f2
        printf 'no newline' >nonl
        printf 'x\ty  z\r\nq\n\n\nlast' >ws
        : >empty
        printf 'Foo foo FOO\nbar foobar\n\nfoo-bar\n' >g1
        printf 'a\0b\351\nc' >bin
        printf 'x\n' >old
        mkdir dd
        ln -s f1 lnk
        ln -s nothere dangling
        touch -t 202001010000 f1 f2 nonl ws empty g1 bin
        touch -t 201901010000 old
        md5sum f1 >sums 2>/dev/null || :
        md5sum f1 f2 >sums_ok 2>/dev/null || :
        { md5sum f1; echo junk; echo 'deadbeefdeadbeefdeadbeefdeadbeef  f2'; echo 'deadbeefdeadbeefdeadbeefdeadbeef  nofile'; } >sums_mixed 2>/dev/null || :
        printf 'junk\nmore junk\n' >allbad
        md5sum --tag f1 >tagged 2>/dev/null || :
    )
}

# is_gnu TOOL   the tool exists and says it is GNU (BSD grep says "BSD grep, GNU compatible": that is not GNU)
is_gnu() { command -v "$1" >/dev/null 2>&1 && "$1" --version 2>&1 </dev/null | grep -v BSD | grep -q GNU; }

# real_tool CMD   the real command to compare cmd.CMD with in the flavor; status 1 when there is none
real_tool() {
    local base=$1 want=$flavor cand
    case $1 in
        gnustat) base=stat want=gnu ;;
        bsdstat) base=stat want=bsd ;;
        stat)    base=stat ;;
    esac
    case $want in
        bsd)
            command -v "$base" >/dev/null 2>&1 || return 1
            ! is_gnu "$base" || return 1
            echo "$base" ;;
        gnu)
            for cand in "g$base" "$base"; do
                # cmd.stat runs the system's own stat in the flavor: a g-prefixed one is not what it would run
                [ "$1" != stat ] || [ "$cand" = stat ] || continue
                if is_gnu "$cand"; then echo "$cand"; return 0; fi
            done
            return 1 ;;
    esac
}

# listing   what the directory holds afterwards: name, type, size (regular files), atime and mtime; a time within
# two minutes of now prints as NOW
listing() {
    (cd "$W" && perl -MTime::HiRes=lstat,time -e 'opendir(D, "."); my $now = time;
        for my $n (sort grep { $_ ne "." && $_ ne ".." } readdir(D)) {
            my @s = lstat($n); my $t = (-l $n) ? "l" : ((-d $n) ? "d" : "f");
            my $f = sub { my $x = shift; return "NOW" if abs($x - $now) < 120; my $v = sprintf("%.6f", $x); $v =~ s/(\.\d*?)0+$/$1/; $v =~ s/\.$//; $v };
            printf "./%s %s %s %s %s\n", $n, $t, ($t eq "f" ? $s[7] : "-"), $f->($s[8]), $f->($s[9]);
        }')
}

# shq ARGS...   the arguments, each in single quotes, for eval in any shell
shq() {
    local a q="'" out=
    for a in "$@"; do
        out="$out '${a//$q/$q\\$q$q}'"
    done
    printf '%s' "$out"
}

# run_side SIDE STDIN ARGS...   one side in a fresh fixture directory; leaves $T/SIDE.{out,err,rc,dir}
run_side() {
    local side=$1 in=$2 inf=/dev/null
    shift 2
    [ -z "$fresh" ] || mkfix
    [ -z "$in" ] || inf=$W/$in
    case $side in
        cmd)
            (
                export SHLIBS_LIB=$ROOT/lib CMDDIFF_ROOT=$ROOT CMDDIFF_CMD=$cmdname
                # cmd.gnustat and cmd.bsdstat pass the system's stat through when the flavor says it is theirs:
                # forcing the flavor would run the wrong stat, so they get the system's own
                case $cmdname in gnustat|bsdstat) ;; *) export __SHLIBS_CMD_FLAVOR=$flavor ;; esac
                CMDDIFF_ARGS=$(shq "$@"); export CMDDIFF_ARGS
                cd "$W" && limit "$sh_bin" -c '
. "$CMDDIFF_ROOT/shlibs"
shlibs.import "cmd.$CMDDIFF_CMD"
eval "set -- $CMDDIFF_ARGS"
"__cmd_$CMDDIFF_CMD" "$@"
'
            ) <"$inf" >"$T/cmd.out" 2>"$T/cmd.err"
            echo $? >"$T/cmd.rc" ;;
        real)
            ( cd "$W" && limit "$realtool" "$@" ) <"$inf" >"$T/real.out" 2>"$T/real.err"
            echo $? >"$T/real.rc" ;;
    esac
    listing >"$T/$side.dir"
}

# normalise SIDE   the outputs of SIDE without the program-name prefix, and the #norm expression applied
normalise() {
    local side=$1 s
    for s in out err; do
        sed -E "s/^(cmd\\.)?(g)?($cmdname|$realtool): //" "$T/$side.$s" >"$T/$side.$s.n"
        [ -z "$norm" ] || { sed -E "$norm" "$T/$side.$s.n" >"$T/x" && mv "$T/x" "$T/$side.$s.n"; }
    done
    cp "$T/$side.dir" "$T/$side.dir.n"
    sed -E "${norm:-s/^//}" "$T/$side.dir" | sort >"$T/$side.dir.n"
}

show() { # SIDE
    printf '   %-4s rc=%s out=[%s] err=[%s]' "$1" "$(cat "$T/$1.rc")" \
        "$(head -c 200 "$T/$1.out.n" | tr '\n\0' '|~')" "$(head -c 200 "$T/$1.err.n" | tr '\n' '|')"
    cmp -s "$T/cmd.dir.n" "$T/real.dir.n" || printf ' dir=[%s]' "$(tr '\n' '|' <"$T/$1.dir.n" | head -c 200)"
    echo
}

total_diff=0
fresh=
run_cmd() {
    local cmdname=$1 cases=$ROOT/test/diff/$1.cases realtool line in norm= only= msg= same=0 diff=0 n=0
    [ -f "$cases" ] || return 0
    realtool=$(real_tool "$cmdname") || { echo "== $cmdname: skipped (no $flavor tool to compare with)"; return 0; }
    # a command that changes the directory starts each side from fresh fixtures; the others share one set, so
    # that inode numbers and birth times agree between the sides
    case $cmdname in touch|mktemp) fresh=1 ;; *) fresh=; mkfix ;; esac
    [ "$quiet" ] || echo "== $cmdname vs $realtool ($flavor; cmd.$cmdname in $sh_bin)"
    while IFS= read -r line || [ -n "$line" ]; do
        case $line in
            '') continue ;;
            '#norm '*) norm=${line#'#norm '}; continue ;;
            '#gnu'|'#bsd') only=${line#'#'}; continue ;;
            '#all') only=; continue ;;
            '#msg') msg=1; continue ;;
            '#exact') msg=; continue ;;
            '#'*) continue ;;
        esac
        [ -z "$only" ] || [ "$only" = "$flavor" ] || continue
        in=
        case $line in '<'*) in=${line#<}; in=${in%% *}; line=${line#"<$in"}; line=${line# } ;; esac
        eval "set -- $line"
        n=$((n + 1))
        run_side cmd "$in" "$@"
        run_side real "$in" "$@"
        normalise cmd
        normalise real
        if [ -n "$msg" ]; then : >"$T/cmd.err.n"; : >"$T/real.err.n"; fi
        if cmp -s "$T/cmd.out.n" "$T/real.out.n" && cmp -s "$T/cmd.err.n" "$T/real.err.n" &&
           cmp -s "$T/cmd.rc" "$T/real.rc" && cmp -s "$T/cmd.dir.n" "$T/real.dir.n"; then
            same=$((same + 1))
        else
            diff=$((diff + 1))
            if [ -z "$quiet" ]; then
                echo "DIFF  $cmdname $line${in:+   (stdin $in)}"
                show cmd
                show real
            fi
        fi
    done <"$cases"
    echo "-- $cmdname: $same same, $diff differ (of $n)"
    total_diff=$((total_diff + diff))
}

[ $# -gt 0 ] || set -- cat head tail wc grep md5sum mktemp touch stat gnustat bsdstat
for c in "$@"; do run_cmd "$c"; done
echo "== total differences: $total_diff"
[ -n "$report" ] || [ "$total_diff" -eq 0 ]
