
# import: ext.rm.remove
# import: ext.mv.move
# import: ext.cp.fscopy
# import: ext.mkdir.mkdir
# import: ext.rmdir.rmdir
# import: ext.chmod.chmod
# import: ext.touch.touch
# import: ext.mkfifo.mkfifo
# import: ext.readlink.readlink
# import: ext.perl.remove
# import: ext.perl.move
# import: ext.perl.fscopy
# import: ext.perl.mkdir
# import: ext.perl.rmdir
# import: ext.perl.chmod
# import: ext.perl.touch
# import: ext.perl.mkfifo
# import: ext.perl.readlink
# import: ext.python3.remove
# import: ext.python3.move
# import: ext.python3.fscopy
# import: ext.python3.mkdir
# import: ext.python3.rmdir
# import: ext.python3.chmod
# import: ext.python3.touch
# import: ext.python3.mkfifo
# import: ext.python3.readlink

# The real tool and the perl and python3 fallbacks leave the same files behind and answer the same status, wherever a
# fallback answers at all (a fallback that declines with status 1 is not compared).  Each scenario runs in a fresh tree.

_have() { command -v "$1" >/dev/null 2>&1; }
_call() { _cc=ext.$1.$2; shift 2; eval "$_cc \"\$@\""; }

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
    rm -rf "$TEST_DIR/w"; mkdir -p "$TEST_DIR/w/d/e" "$TEST_DIR/w/empty"; cd "$TEST_DIR/w" || return 1
    printf 'one' > a; printf 'two' > d/b; printf 'three' > d/e/c; chmod 640 a; ln -s a lnk; ln -s nowhere dangling
}

# _agree FUNCTION REAL ARGS...: run in a fresh tree with REAL, perl and python3; the trees and statuses must equal REAL's.
_agree() {
    local _f=$1 _real=$2 _t _ref_tree _ref_rc _ref_out _tr _rc _out
    shift 2
    _fresh; umask 022
    _out=$(_call "$_real" "$_f" "$@" 2>/dev/null); _ref_rc=$?; _ref_out=$_out
    [ "$_ref_rc" != 127 ] || fail "ext.$_real.$_f not found"
    _ref_tree=$(_tree)
    for _t in perl python3; do
        _have "$_t" || continue
        _fresh; umask 022
        _out=$(_call "$_t" "$_f" "$@" 2>/dev/null); _rc=$?
        [ "$_rc" != 127 ] || fail "ext.$_t.$_f not found"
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
test_mkfifo() {
    _agree mkfifo mkfifo f; _agree mkfifo mkfifo a; _agree mkfifo mkfifo d/f empty/g; _agree mkfifo mkfifo nodir/f
}
test_readlink() {
    _agree readlink readlink lnk; _agree readlink readlink a; _agree readlink readlink nothing
    _agree readlink readlink dangling
}
