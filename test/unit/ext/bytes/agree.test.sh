# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.od.dump
# import: ext.tool.od.random
# import: ext.tool.hexdump.dump
# import: ext.tool.hexdump.random
# import: ext.tool.dd.read
# import: ext.tool.dd.copy
# import: ext.tool.perl.dump
# import: ext.tool.perl.random
# import: ext.tool.perl.read
# import: ext.tool.perl.copy
# import: ext.tool.python3.dump
# import: ext.tool.python3.random
# import: ext.tool.python3.read
# import: ext.tool.python3.copy

# Every installed provider of a bytes question gives the answer of the first one that answers (status 0 or 3), the
# numbers compared one space apart (od and hexdump lay them out differently); a provider that declines (status 1) is not
# compared.  Random bytes cannot be equal: each provider must give COUNT numbers from 0 to 255.

_have() { command -v "$1" >/dev/null 2>&1; }
_call() { _cc=ext.tool.$1.$2; shift 2; eval "$_cc \"\$@\""; }

# _norm TEXT: the numbers one space apart.
_norm() {
    local _l=$1 _w _n=
    set -f
    for _w in $(printf '%s\n' "$_l"); do _n="$_n $_w"; done
    set +f
    printf '%s' "${_n# }"
}

# _allbytes FILE: the bytes 0 to 255 in order, then 'abcd'.
_allbytes() {
    local _i=0 _s=
    while [ "$_i" -lt 256 ]; do _s="$_s\\$(printf '%03o' "$_i")"; _i=$((_i + 1)); done
    printf "${_s}abcd" > "$1"
}

_setup() {
    _allbytes "$TEST_DIR/all"; : > "$TEST_DIR/zero"; printf 'x' > "$TEST_DIR/one"
    printf '\000\000\n\000' > "$TEST_DIR/nul"
}

# _agree FUNCTION "TOOLS" STDIN ARGS...: ARGS then an out variable, standard input from STDIN; every tool that
# answers gives the first one's status and numbers.
_agree() {
    local _f=$1 _rest=$2 _in=$3 _t _rc _r _ref= _reft=
    shift 3
    while [ -n "$_rest" ]; do
        _t=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        _o=; _call "$_t" "$_f" "$@" _o < "$_in" 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.$_f not found"
        case $_rc in 0|3) ;; *) continue ;; esac
        _r="$_rc/$(_norm "$_o")"
        if [ -z "$_reft" ]; then _ref=$_r; _reft=$_t; continue; fi
        [ "$_r" = "$_ref" ] || fail "$_f $* <${_in##*/} ($_reft vs $_t): [$_ref] vs [$_r]"
    done
    [ -n "$_reft" ] || fail "$_f $* <${_in##*/}: no tool answered"
}

# _status FUNCTION "TOOLS" ARGS...: every tool gives the same status (none may answer: a file that cannot be read is
# status 1 for the dump tools, so the topic tries the next one).
_status() {
    local _f=$1 _rest=$2 _t _rc _ref= _reft=
    shift 2
    while [ -n "$_rest" ]; do
        _t=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        _have "$_t" || continue
        _o=; _call "$_t" "$_f" "$@" _o </dev/null 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.$_f not found"
        if [ -z "$_reft" ]; then _ref=$_rc; _reft=$_t; continue; fi
        [ "$_rc" = "$_ref" ] || fail "$_f $* ($_reft vs $_t): status $_ref vs $_rc"
    done
}

# dump FILE OFFSET LIMIT: the whole file, an offset, a limit, both, past the end, standard input (FILE empty).
test_dump_agrees() {
    local _d=$TEST_DIR _T='od hexdump perl python3'
    _setup
    _agree dump "$_T" /dev/null "$_d/all" '' ''
    _agree dump "$_T" /dev/null "$_d/all" 250 ''
    _agree dump "$_T" /dev/null "$_d/all" '' 7
    _agree dump "$_T" /dev/null "$_d/all" 9 3
    _agree dump "$_T" /dev/null "$_d/all" 0 260
    _agree dump "$_T" /dev/null "$_d/all" 255 100
    _agree dump "$_T" /dev/null "$_d/all" 1000 ''
    _agree dump "$_T" /dev/null "$_d/zero" '' ''
    _agree dump "$_T" /dev/null "$_d/nul" '' ''
    _status dump "$_T" "$_d/nothing" '' ''
    _agree dump "$_T" "$_d/all" '' '' ''
    _agree dump "$_T" "$_d/all" '' '' 5
    _agree dump "$_T" "$_d/zero" '' '' ''
}

# read FILE OFFSET LIMIT COUNT: dd answers only an OFFSET that is a multiple of COUNT, so those are the shared cases.
test_read_agrees() {
    local _d=$TEST_DIR _T='dd perl python3'
    _setup
    _agree read "$_T" /dev/null "$_d/all" '' '' 16
    _agree read "$_T" /dev/null "$_d/all" 32 '' 16
    _agree read "$_T" /dev/null "$_d/all" 32 5 16
    _agree read "$_T" /dev/null "$_d/all" 256 '' 16
    _agree read "$_T" /dev/null "$_d/all" 512 '' 16
    _agree read "$_T" /dev/null "$_d/all" '' '' 1000
    _agree read "$_T" /dev/null "$_d/nul" '' '' 4
    _agree read "$_T" /dev/null "$_d/zero" '' '' 4
    _agree read "$_T" /dev/null "$_d/nothing" '' '' 4
    _agree read "$_T" "$_d/all" '' '' '' 10
    _agree read "$_T" "$_d/all" '' 3 '' 10
    _agree read "$_T" "$_d/one" '' '' '' 10
    _agree read "$_T" "$_d/zero" '' '' '' 10
}

# copy COUNT GOTVAR: the same bytes written and the same count, from standard input.
_copy() {    # _copy INPUT COUNT
    local _t _rc _got _ref= _reft=
    for _t in dd perl python3; do
        _have "$_t" || continue
        _got=; _call "$_t" copy "$2" _got < "$1" > "$TEST_DIR/out.$_t" 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.copy not found"
        [ "$_rc" = 1 ] && continue
        if [ -z "$_reft" ]; then _ref="$_rc/$_got"; _reft=$_t; continue; fi
        [ "$_rc/$_got" = "$_ref" ] || fail "copy ${1##*/} $2 ($_reft vs $_t): [$_ref] vs [$_rc/$_got]"
        cmp -s "$TEST_DIR/out.$_reft" "$TEST_DIR/out.$_t" || fail "copy ${1##*/} $2 ($_reft vs $_t): the bytes differ"
    done
    [ -n "$_reft" ] || fail "copy ${1##*/} $2: no tool answered"
}
test_copy_agrees() {
    _setup
    _copy "$TEST_DIR/all" 4096; _copy "$TEST_DIR/all" 10; _copy "$TEST_DIR/nul" 4096; _copy "$TEST_DIR/zero" 16
    _copy "$TEST_DIR/one" 1
}

# random COUNT: COUNT numbers, each from 0 to 255.
test_random_has_the_same_form() {
    local _t _c _o _rc _n _w
    for _c in 1 16 300; do
        for _t in od hexdump perl python3; do
            _o=; _call "$_t" random "$_c" _o 2>/dev/null; _rc=$?
            [ "$_rc" != 127 ] || fail "ext.tool.$_t.random not found"
            [ "$_rc" = 0 ] || continue
            _n=0
            set -f
            for _w in $(printf '%s\n' "$_o"); do
                case $_w in ''|*[!0-9]*) fail "random $_c ($_t): [$_w] is not a number" ;; esac
                [ "$_w" -le 255 ] 2>/dev/null || fail "random $_c ($_t): $_w is above 255"
                _n=$((_n + 1))
            done
            set +f
            [ "$_n" = "$_c" ] || fail "random $_c ($_t): $_n numbers"
        done
    done
}
