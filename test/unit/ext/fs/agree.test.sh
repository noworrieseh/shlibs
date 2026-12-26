# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# import: ext.tool.rm.remove
# import: ext.tool.mv.move
# import: ext.tool.cp.fscopy
# import: ext.tool.mkdir.mkdir
# import: ext.tool.rmdir.rmdir
# import: ext.tool.chmod.chmod
# import: ext.tool.touch.touch
# import: ext.tool.mkfifo.mkfifo
# import: ext.tool.readlink.readlink
# import: ext.tool.perl.remove
# import: ext.tool.perl.move
# import: ext.tool.perl.fscopy
# import: ext.tool.perl.mkdir
# import: ext.tool.perl.rmdir
# import: ext.tool.perl.chmod
# import: ext.tool.perl.touch
# import: ext.tool.perl.mkfifo
# import: ext.tool.perl.readlink
# import: ext.tool.python3.remove
# import: ext.tool.python3.move
# import: ext.tool.python3.fscopy
# import: ext.tool.python3.mkdir
# import: ext.tool.python3.rmdir
# import: ext.tool.python3.chmod
# import: ext.tool.python3.touch
# import: ext.tool.touch.settimes
# import: ext.tool.perl.settimes
# import: ext.tool.python3.settimes
# import: ext.tool.python3.mkfifo
# import: ext.tool.python3.readlink
# import: ext.tool.cat.cat
# import: ext.tool.perl.cat
# import: ext.tool.python3.cat
# import: ext.tool.gnustat
# import: ext.tool.bsdstat
# import: ext.tool.perl
# import: ext.tool.python3
# import: ext.tool.python3.file_info

# The real tool and the perl and python3 fallbacks leave the same files behind and answer the same status, wherever a
# fallback answers at all (a fallback that declines with status 1 is not compared).  Each scenario runs in a fresh tree.

_have() { command -v "$1" >/dev/null 2>&1; }
_call() { _cc=ext.tool.$1.$2; shift 2; eval "$_cc \"\$@\""; }

# _tree: what is under the current directory: type, mode, contents or link target.
_tree() {
    find . | LC_ALL=C sort | while IFS= read -r _p; do
        if [ -L "$_p" ]; then printf '%s L %s\n' "$_p" "$(readlink "$_p")"
        elif [ -d "$_p" ]; then printf '%s D %s\n' "$_p" "$(ls -ldn "$_p" | cut -c1-10)"
        elif [ -p "$_p" ]; then printf '%s P %s\n' "$_p" "$(ls -ln "$_p" | cut -c1-10)"
        else printf '%s F %s %s\n' "$_p" "$(ls -ln "$_p" | cut -c1-10)" "$(cat "$_p")"; fi
    done
}

_fresh() {
    # a case can leave a directory of mode 0 behind (mkdir -m 0), which the rm of some systems (macOS 15) cannot enter.
    # Out of w first: ksh93 skips a cd to the directory $PWD already names, so it would stay in the deleted one.
    cd "$TEST_DIR" || return 1
    chmod -R u+rwx "$TEST_DIR/w" 2>/dev/null
    rm -rf "$TEST_DIR/w"; mkdir -p "$TEST_DIR/w/d/e" "$TEST_DIR/w/empty"; cd "$TEST_DIR/w" || return 1
    printf 'one' > a; printf 'two' > d/b; printf 'three' > d/e/c; chmod 640 a; ln -s a lnk; ln -s nowhere dangling
}

# _agree FUNCTION REAL ARGS...: run in a fresh tree with REAL, perl and python3; the trees and statuses must equal REAL's.
_agree() {
    local _f=$1 _real=$2 _t _ref_tree _ref_rc _ref_out _tr _rc _out
    shift 2
    _fresh; umask 022
    _out=$(_call "$_real" "$_f" "$@" 2>/dev/null); _ref_rc=$?; _ref_out=$_out
    [ "$_ref_rc" != 127 ] || fail "ext.tool.$_real.$_f not found"
    _ref_tree=$(_tree)
    for _t in perl python3; do
        _have "$_t" || continue
        _fresh; umask 022
        _out=$(_call "$_t" "$_f" "$@" 2>/dev/null); _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.$_f not found"
        [ "$_rc" = 1 ] && continue
        _tr=$(_tree)
        [ "$_rc" = "$_ref_rc" ] || fail "$_f $* ($_t): status $_ref_rc vs $_rc"
        [ "$_out" = "$_ref_out" ] || fail "$_f $* ($_t): output [$_ref_out] vs [$_out]"
        [ "$_tr" = "$_ref_tree" ] || fail "$_f $* ($_t): tree differs
$_ref_tree
---
$_tr"
    done
}

test_remove() {
    _agree remove rm -- a; _agree remove rm -- a nothing d/b; _agree remove rm -- lnk dangling
    _agree remove rm -r -- d; _agree remove rm -r -- a d empty nothing; _agree remove rm -- d
}
test_move() {
    _agree move mv a z; _agree move mv a d; _agree move mv d empty; _agree move mv nothing z
    _agree move mv lnk z; _agree move mv d d2; _agree move mv a d/b
}
test_copy() {
    _agree fscopy cp a z; _agree fscopy cp a d/b; _agree fscopy cp a d; _agree fscopy cp nothing z; _agree fscopy cp lnk z
    _agree fscopy cp d z
}
test_mkdir() {
    _agree mkdir mkdir -- n; _agree mkdir mkdir -- d; _agree mkdir mkdir -p -- d x/y/z; _agree mkdir mkdir -- x/y
    _agree mkdir mkdir -m 700 -- n; _agree mkdir mkdir -p -m 750 -- x/y; _agree mkdir mkdir -m 0 -- n
    chmod -R u+rwx "$TEST_DIR/w" 2>/dev/null   # so that the harness can remove it
}
test_rmdir() {
    _agree rmdir rmdir -- empty; _agree rmdir rmdir -- d; _agree rmdir rmdir -- nothing empty; _agree rmdir rmdir -- a
}
test_chmod() {
    _agree chmod chmod 600 a; _agree chmod chmod 0755 d; _agree chmod chmod 7 a; _agree chmod chmod 600 nothing a
    _agree chmod chmod 640 lnk
}
test_touch() {
    _agree touch touch n; _agree touch touch a; _agree touch touch d/n a
    _agree touch touch nodir/n
}

# _times: the access and modification time (seconds) of some files, without following links.
_times() {
    perl -e 'for (@ARGV) { my @s = lstat($_); print $s[8] // "-", " ", $s[9] // "-", " $_\n" }' a d d/b lnk dangling nothing 2>/dev/null ||
        python3 -c 'import os,sys
for f in sys.argv[1:]:
    try:
        s=os.lstat(f); print(int(s.st_atime), int(s.st_mtime), f)
    except OSError: print("- -", f)' a d d/b lnk dangling nothing
}

# _pin: every file at one fixed time, so that a time a case leaves alone is the same in every run.
_pin() { touch -t 200101010000 a d d/b d/e 2>/dev/null; touch -h -t 200101010000 lnk dangling 2>/dev/null; }

# _agree_times ARGS...: ext.tool.touch.settimes, the reference, and the perl and python3 ones leave the same times and the
# same status (a provider that declines with status 1 is not compared).
_agree_times() {
    local _t _ref _refrc _rc
    _fresh; _pin
    ext.tool.touch.settimes "$@" 2>/dev/null; _refrc=$?
    [ "$_refrc" != 1 ] || fail "settimes $*: touch declined"
    _ref=$(_times)
    for _t in perl python3; do
        _have "$_t" || continue
        _fresh; _pin
        _call "$_t" settimes "$@" 2>/dev/null; _rc=$?
        [ "$_rc" != 1 ] || continue
        [ "$_rc" = "$_refrc" ] || fail "settimes $* ($_t): status $_refrc vs $_rc"
        [ "$(_times)" = "$_ref" ] || fail "settimes $* ($_t): times differ
$_ref
---
$(_times)"
    done
}
test_settimes() {
    _agree_times 1600000000 1600000100 a; _agree_times 1600000000 1600000100 a d/b d
    _agree_times - 1500000000 a; _agree_times 1400000000 - a
    _agree_times 1600000000 1600000100 nothing; _agree_times 1600000000 1600000100 nothing a
    _agree_times 1600000000 1600000100 lnk; _agree_times 1600000000 1600000100 dangling
    _agree_times -h 1600000000 1600000100 lnk; _agree_times -h 1600000000 1600000100 dangling
    _agree_times -86400 -1 a
}
test_mkfifo() {
    _agree mkfifo mkfifo f; _agree mkfifo mkfifo a; _agree mkfifo mkfifo d/f empty/g; _agree mkfifo mkfifo nodir/f
}
test_readlink() {
    _agree readlink readlink lnk; _agree readlink readlink a; _agree readlink readlink nothing
    _agree readlink readlink dangling
}

# _same FUNCTION "TOOLS" ARGS...: ARGS then an out variable.  Every tool that answers (status 0 or 3) gives the status and
# the value of the first one that answered; a tool that declines (1) is not compared.  At least one must answer.
_same() {
    local _f=$1 _rest=$2 _t _rc _r _ref= _reft=
    shift 2
    while [ -n "$_rest" ]; do    # zsh does not split an unquoted variable
        _t=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        _o=; _call "$_t" "$_f" "$@" _o 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.$_f not found"
        case $_rc in 0|3) ;; *) continue ;; esac
        _r="$_rc/$_o"
        if [ -z "$_reft" ]; then _ref=$_r; _reft=$_t; continue; fi
        [ "$_r" = "$_ref" ] || fail "$_f $* ($_reft vs $_t): [$_ref] vs [$_r]"
    done
    [ -n "$_reft" ] || fail "$_f $*: no tool answered"
}

# _allbytes FILE: the bytes 0 to 255 in order.
_allbytes() {
    local _i=0 _s=
    while [ "$_i" -lt 256 ]; do _s="$_s\\$(printf '%03o' "$_i")"; _i=$((_i + 1)); done
    printf "$_s" > "$1"
}

test_stat_fields() {
    local _p _q
    _fresh
    chmod 4751 a 2>/dev/null || chmod 751 a
    touch -t 200101020304 a; mkfifo f; : > zero; ln a hard; _allbytes bin
    for _p in a hard zero bin d empty f lnk dangling nothing; do
        for _q in size mtime atime ctime mode owner_id gid nlink; do
            _same "$_q" 'gnustat bsdstat perl python3' "$_p"
        done
    done
}

# _same_info ARGS...: the three ext.tool.*.file_info providers give the same record.  python3 may know the birth time
# only as a floating point number (to about a tenth of a microsecond), so the last word, btime_ns, is compared within 1000.
_same_info() {
    local _t _rc _o _ref= _reft= _head _bt _refbt= _d
    for _t in gnustat bsdstat python3; do
        _o=; _call "$_t" file_info "$@" _o 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.file_info not found"
        case $_rc in 0|3) ;; *) continue ;; esac
        if [ "$_rc" = 3 ]; then _head=3/; _bt=0; else _head="0/${_o% *}"; _bt=${_o##* }; fi
        if [ -z "$_reft" ]; then _ref=$_head; _refbt=$_bt; _reft=$_t; continue; fi
        [ "$_head" = "$_ref" ] || fail "file_info $* ($_reft vs $_t): [$_ref] vs [$_head]"
        _d=$(( _bt - _refbt ))
        [ "$_d" -ge -1000 ] && [ "$_d" -le 1000 ] || fail "file_info $* ($_reft vs $_t): btime_ns $_refbt vs $_bt"
    done
    [ -n "$_reft" ] || fail "file_info $*: no tool answered"
}

test_file_info() {
    local _p
    _fresh
    touch -t 200101020304 a; mkfifo f; ln a hard
    for _p in a hard d empty f lnk dangling nothing; do
        _same_info "$_p"
        _same_info -L "$_p"
    done
}

# _cat ARGS...: every cat provider writes the same bytes and gives the same status (standard input is $TEST_DIR/in).
_cat() {
    local _t _rc _ref_rc= _reft=
    for _t in cat perl python3; do
        _have "$_t" || continue
        _call "$_t" cat "$@" < "$TEST_DIR/in" > "$TEST_DIR/out.$_t" 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.cat not found"
        [ "$_rc" = 1 ] && continue
        if [ -z "$_reft" ]; then _ref_rc=$_rc; _reft=$_t; continue; fi
        [ "$_rc" = "$_ref_rc" ] || fail "cat $* ($_reft vs $_t): status $_ref_rc vs $_rc"
        cmp -s "$TEST_DIR/out.$_reft" "$TEST_DIR/out.$_t" || fail "cat $* ($_reft vs $_t): the output differs"
    done
    [ -n "$_reft" ] || fail "cat $*: no tool answered"
}

test_cat() {
    _fresh
    printf 'in\000put\n' > "$TEST_DIR/in"; _allbytes bin; : > zero; printf 'no newline' > nonl
    _cat a; _cat a d/b d/e/c; _cat bin; _cat zero; _cat nonl a; _cat -; _cat a - d/b; _cat lnk
    _cat a nothing d/b; _cat nothing; _cat dangling; _cat d; _cat a d d/b
}
