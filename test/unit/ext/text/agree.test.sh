# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sed.groups
# import: ext.tool.sed.resub
# import: ext.tool.awk.match
# import: ext.tool.awk.lt
# import: ext.tool.expr.lt
# import: ext.tool.perl.groups
# import: ext.tool.perl.resub
# import: ext.tool.perl.match
# import: ext.tool.perl.lt
# import: ext.tool.perl.sort
# import: ext.tool.perl.tagsplit
# import: ext.tool.python3.groups
# import: ext.tool.python3.resub
# import: ext.tool.python3.match
# import: ext.tool.python3.lt
# import: ext.tool.python3.sort
# import: ext.tool.python3.tagsplit
# import: ext.tool.sort.sort
# import: ext.tool.tr.tagsplit
# import: ext.tool.tr.case
# import: ext.tool.awk.case
# import: ext.tool.perl.case

# Every installed provider of a topic function gives the same answer wherever it answers at all (status 0 or 3);
# a provider that declines (status 1 or 2) is not compared.  The first provider in each list is the reference.

_have() { command -v "$1" >/dev/null 2>&1; }

# _call TOOL FUNCTION ARGS...: ext.tool.TOOL.FUNCTION ARGS.  The name is an alias, so it is expanded by eval.
_call() { _cc=ext.tool.$1.$2; shift 2; eval "$_cc \"\$@\""; }

# _cmp LABEL REFERENCE-RESULT RESULT: fail when the two differ.
_cmp() { [ "$2" = "$3" ] || fail "$1: expected [$2] got [$3]"; }

# _res STATUS OUT: the result word, or nothing when the tool declined.
_res() { case $1 in 127) fail "tool function not found" ;; 0|3) printf '%s/%s' "$1" "$2" ;; *) printf 'declined' ;; esac; }

_EREs='abc|a+b|(a)(b)(c)|[a-c]+|[^b]+|^a|c$|a.c|x*|a{2}|(a{1,2})b|([a-z]+)-([0-9]+)|[[:alpha:]]+|[0-9]{2,3}|\.|a\.b|\(a\)|[]a]|b?c|(a)(b)?c|(((a)))|a+|.|^$|^ *|a b|\\|(ab)|(a*)b'
_TEXTs='abc|aabbcc|xx abc|a.c|a(b)c|ab-12 y|ca-9|aaa|   a|a\b||b|1234|a b|zzz|ABC|aXbc'

_each() {    # _each CALLBACK LIST: CALLBACK once per |-separated word (a word may be empty).
    _l=$2
    while :; do
        case $_l in
            *'|'*) _w=${_l%%'|'*}; _l=${_l#*'|'} ;;
            *) _w=$_l; _l= ;;
        esac
        "$1" "$_w"
        [ -n "$_l" ] || break
    done
}

_groups_for() {    # ERE _t
    _re=$1
    _each _groups_text "$_TEXTs"
}
_groups_text() {
    _ref=; _first=1
    for _t in sed perl python3; do
        _have "$_t" || continue
        _o=
        _call "$_t" groups "$_re" "$1" _o 2>/dev/null; _rc=$?
        _r=$(_res "$_rc" "$_o")
        if [ -n "$_first" ]; then _ref=$_r; _first=; continue; fi
        [ "$_r" = declined ] || [ "$_ref" = declined ] || _cmp "groups '$_re' '$1' ($_t)" "$_ref" "$_r"
    done
}
test_groups_agree() { _each _groups_for "$_EREs"; }

_match_for() {
    _re=$1
    _each _match_text "$_TEXTs"
}
_match_text() {
    for _i in 0 1; do
        _first=1
        for _t in awk perl python3; do
            _have "$_t" || continue
            _o=
            _call "$_t" match "$_i" "$_re" "$1" _o 2>/dev/null; _rc=$?
            _r=$(_res "$_rc" "$_o")
            if [ -n "$_first" ]; then _ref=$_r; _first=; continue; fi
            [ "$_r" = declined ] || [ "$_ref" = declined ] || _cmp "match -i=$_i '$_re' '$1' ($_t)" "$_ref" "$_r"
        done
    done
}
test_match_agree() { _each _match_for "$_EREs"; }

_REPLs='-|<&>|\1|\2\1|[&]|\&|x\\y|'
_resub_for() {
    _re=$1
    _each _resub_repl "$_REPLs"
}
_resub_repl() {
    _rp=$1
    _each _resub_text "$_TEXTs"
}
_resub_text() {
    _first=1
    for _t in sed perl python3; do
        _have "$_t" || continue
        _o=
        _call "$_t" resub "$_re" "$_rp" "$1" _o 2>/dev/null; _rc=$?
        _r=$(_res "$_rc" "$_o")
        if [ -n "$_first" ]; then _ref=$_r; _first=; continue; fi
        [ "$_r" = declined ] || [ "$_ref" = declined ] || _cmp "resub '$_re' '$_rp' '$1' ($_t)" "$_ref" "$_r"
    done
}
test_resub_agree() { _each _resub_for "$_EREs"; }

test_lt_agree() {
    for _a in a B b 10 9 '' ab a1 -a 1e2 0x10 ' ' 'a b' Z z; do
        for _b in a B b 10 9 '' ab a1 -a 1e2 0x10 ' ' 'a b' Z z; do
            _ref=
            for _t in expr awk perl python3; do
                _have "$_t" || continue
                _call "$_t" lt "$_a" "$_b" 2>/dev/null; _rc=$?
                [ "$_rc" != 127 ] || fail "tool function not found: $_t"
                if [ -z "$_ref" ]; then _ref=$_rc; continue; fi
                _cmp "lt '$_a' '$_b' ($_t)" "$_ref" "$_rc"
            done
        done
    done
}

test_sort_agree() {
    _in=$(printf 'b\nB\na\n10\n9\n\n a\nab\na b\nZ\nz\n~\n!\n')
    _ref=$(printf '%s\n' "$_in" | ext.tool.sort.sort)
    for _t in perl python3; do
        _have "$_t" || continue
        _o=$(printf '%s\n' "$_in" | _call "$_t" sort)
        _cmp "sort ($_t)" "$_ref" "$_o"
    done
    _ref=$(printf 'x\nb\nA' | ext.tool.sort.sort)
    for _t in perl python3; do
        _have "$_t" || continue
        _o=$(printf 'x\nb\nA' | _call "$_t" sort)
        _cmp "sort without a last newline ($_t)" "$_ref" "$_o"
    done
}

test_tagsplit_agree() {
    printf '<a href="x">one</a>\r\n<b>\ttwo\n</b>\000<p>' > "$TEST_DIR/h"
    _ref=$(ext.tool.tr.tagsplit "$TEST_DIR/h"; echo .)
    for _t in perl python3; do
        _have "$_t" || continue
        _o=$(_call "$_t" tagsplit "$TEST_DIR/h"; echo .)
        _cmp "tagsplit ($_t)" "$_ref" "$_o"
    done
}

test_case_agree() {
    for _l in C POSIX en_US.UTF-8 de_DE.UTF-8 tr_TR.UTF-8 nonexistent; do
        for _d in upper lower; do
            for _x in 'Hello, World' 'abcXYZ 019' 'iI' 'a	b' "$(printf 'ab\n\n.')" ''; do
                # tr is the reference; a tr that cannot convert UTF-8 letters (GNU's changes bytes) declines in a
                # UTF-8 locale, and awk is the reference where it answers
                _call tr case "$_d" "$_l" "$_x" _ref; _rc=$?
                [ "$_rc" != 127 ] || fail "tool function not found: tr case"
                if [ "$_rc" != 0 ]; then _call awk case "$_d" "$_l" "$_x" _ref 2>/dev/null || continue; fi
                for _t in awk perl; do
                    _call $_t case "$_d" "$_l" "$_x" _o 2>/dev/null; _rc=$?
                    [ "$_rc" != 127 ] || fail "tool function not found: $_t case"
                    [ "$_rc" = 1 ] || _cmp "case $_d $_l '$_x' ($_t)" "$_ref" "$_o"
                done
            done
        done
    done
}
