# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.date
# import: ext.tool.perl.format
# import: ext.tool.perl.epoch
# import: ext.tool.perl.parse
# import: ext.tool.perl.isdst
# import: ext.tool.perl.now_sec
# import: ext.tool.perl.now_millis
# import: ext.tool.perl.now_micro
# import: ext.tool.perl.monotonic
# import: ext.tool.python3.format
# import: ext.tool.python3.epoch
# import: ext.tool.python3.parse
# import: ext.tool.python3.isdst
# import: ext.tool.python3.now_sec
# import: ext.tool.python3.now_millis
# import: ext.tool.python3.now_micro
# import: ext.tool.python3.monotonic

# Every installed provider of a time question gives the answer of the first one that answers (status 0); a provider
# that declines (status 1) is not compared.  The clock readings cannot be equal, so a reading of each tool must fall
# between two readings of the first.  The local zone is fixed (with daylight saving time) so the results do not depend
# on where the test runs.

TZ=America/Toronto; export TZ

_call() { _cc=ext.tool.$1.$2; shift 2; eval "$_cc \"\$@\""; }

# _agree FUNCTION "TOOLS" ARGS...: ARGS then an out variable; every tool that answers gives the first one's value.
_agree() {
    local _f=$1 _rest=$2 _t _rc _ref= _reft=
    shift 2
    while [ -n "$_rest" ]; do    # zsh does not split an unquoted variable
        _t=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        _o=; _call "$_t" "$_f" "$@" _o 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.$_f not found"
        [ "$_rc" = 0 ] || continue
        if [ -z "$_reft" ]; then _ref=$_o; _reft=$_t; continue; fi
        [ "$_o" = "$_ref" ] || fail "$_f $* ($_reft vs $_t): [$_ref] vs [$_o]"
    done
    [ -n "$_reft" ] || fail "$_f $*: no tool answered"
}

# Epochs: 0, the leap day of 2000, 2^31 - 1 and past it, and the seconds around both DST changes of 2023 in Toronto
# (2023-03-12 07:00 UTC, 2023-11-05 06:00 UTC).
_EPOCHS='0 1 951782400 1700000000 2147483647 2147483648 1678604399 1678604400 1699163999 1699164000 1699167600'
_FORMATS='%Y-%m-%d %H:%M:%S|%y %j %U %W %u %w|%a %A %b %B|%I %p %e|%D %T %R|%z|%Z|%%|literal|'

# _each_epoch CMD ARG...: CMD ARG... EPOCH for each of _EPOCHS (zsh does not split an unquoted variable).
_each_epoch() {
    local _l=$_EPOCHS _e
    while [ -n "$_l" ]; do
        _e=${_l%% *}
        case $_l in *' '*) _l=${_l#* } ;; *) _l= ;; esac
        "$@" "$_e"
    done
}

_formats() {    # _formats EPOCH: every format, local and UTC
    local _l=$_FORMATS _f
    while [ -n "$_l" ]; do
        _f=${_l%%'|'*}; _l=${_l#*'|'}
        _agree format 'date perl python3' "$1" "$_f"
        _agree format 'date perl python3' -u "$1" "$_f"
    done
}
test_format_agrees() { _each_epoch _formats; }

# _FIELDS: YEAR MONTH DAY HOUR MINUTE SECOND, one set a line: ordinary days, the leap day, the end of a year, the
# 32-bit edge, the hour before each DST change, the missing hour (gap) and the hour after the repeated one in Toronto,
# and a year before 1900, which only some tools can do.  A time inside the repeated hour (fold) is not here: which of
# its two instants a tool gives is the tool's or the C library's choice (see test_fold below).
_FIELDS='1970 1 1 0 0 0
2000 2 29 12 30 15
1999 12 31 23 59 59
2038 1 19 3 14 8
2023 3 12 1 59 59
2023 3 12 2 30 0
2023 3 12 3 0 0
2023 11 5 0 59 59
2023 11 5 2 0 0
1899 12 31 0 0 0
1600 1 1 0 0 0'

# The field sets come on descriptor 3, from a here-document: the loop runs in this shell (fail is not lost in a
# subshell) and the tools keep standard input.
test_epoch_agrees() {
    local _y _m _d _h _n _s
    while read -r _y _m _d _h _n _s <&3; do
        _agree epoch 'date perl python3' "$_y" "$_m" "$_d" "$_h" "$_n" "$_s"
    done 3<<EOF
$_FIELDS
EOF
}

test_parse_agrees_local_and_utc() {
    local _y _m _d _h _n _s
    while read -r _y _m _d _h _n _s <&3; do
        _agree parse 'date perl python3' "$_y" "$_m" "$_d" "$_h" "$_n" "$_s" 0
        _agree parse 'date perl python3' "$_y" "$_m" "$_d" "$_h" "$_n" "$_s" 1
    done 3<<EOF
$_FIELDS
EOF
}

# The repeated hour: 2023-11-05 01:30 in Toronto happens twice, 1699162200 (EDT) and 1699165800 (EST).  The platform's
# conversion decides which one (lib/time/DESIGN.md): macOS date and python3 give the later, GNU date and perl's
# Time::Local the earlier.  So each tool that answers must give one of the two, and as UTC they all agree.
_in_fold() {    # _in_fold FUNCTION ARGS...: ARGS then an out variable
    local _f=$1 _t _rc
    shift
    for _t in date perl python3; do
        _o=; _call "$_t" "$_f" "$@" _o 2>/dev/null; _rc=$?
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.$_f not found"
        [ "$_rc" = 0 ] || continue
        case $_o in
            1699162200|1699165800) ;;
            *) fail "$_f $* ($_t): [$_o] is neither 1699162200 (EDT) nor 1699165800 (EST)" ;;
        esac
    done
}

test_fold() {
    _in_fold epoch 2023 11 5 1 30 0
    _in_fold parse 2023 11 5 1 30 0 0
    _agree parse 'date perl python3' 2023 11 5 1 30 0 1
}

test_isdst_agrees() { _each_epoch _agree isdst 'perl python3'; }

# _between FUNCTION REF "OTHERS": REF, each of OTHERS, then REF again; an answer of each must lie between REF's two.
_between() {
    local _f=$1 _ref=$2 _rest=$3 _t _a _b _o _rc
    while [ -n "$_rest" ]; do
        _t=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        _a=; _call "$_ref" "$_f" _a 2>/dev/null || return 0    # the reference cannot answer here: nothing to compare
        _o=; _call "$_t" "$_f" _o 2>/dev/null; _rc=$?
        _b=; _call "$_ref" "$_f" _b 2>/dev/null
        [ "$_rc" != 127 ] || fail "ext.tool.$_t.$_f not found"
        [ "$_rc" = 0 ] || continue
        [ "$_a" -le "$_o" ] && [ "$_o" -le "$_b" ] || fail "$_f: $_t [$_o] is not between $_ref's [$_a] and [$_b]"
    done
}

test_clocks_agree() {
    _between now_sec date 'perl python3'
    _between now_millis perl 'date python3'
    _between now_micro perl 'date python3'
    _between monotonic perl 'python3'
}
