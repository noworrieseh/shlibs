# import: ext.perl.parse

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# _tz VALUE: set TZ for the next calls (restore with _tz_restore).  A POSIX rule, so no zoneinfo files
# are needed: EST5EDT with the US rules.
_tz() { _tz_old=${TZ-}; _tz_had=${TZ+x}; TZ=$1; export TZ; }
_tz_restore() { if [ -n "$_tz_had" ]; then TZ=$_tz_old; else unset TZ; fi; }
_US='EST5EDT,M3.2.0,M11.1.0'

# The real perl is used when it is installed; the tests that need it return early otherwise.
_have() { command -v perl >/dev/null 2>&1; }

test_parses_local_time() {
    _have || return 0
    _tz "$_US"; ext.perl.parse '2023-11-14 22:13:20' '%Y-%m-%d %H:%M:%S' v; _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1700018000 "$v"
}

test_parses_utc_with_the_flag() {
    _have || return 0
    _tz "$_US"; ext.perl.parse -u '2023-11-14 22:13:20' '%Y-%m-%d %H:%M:%S' v; _rc=$?; _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1700000000 "$v"
}

test_a_date_without_a_time() {
    _have || return 0
    _tz UTC0; ext.perl.parse -u '2023-11-14' '%Y-%m-%d' v; _tz_restore
    assert_eq 1699920000 "$v"
}

test_printed_without_a_variable() {
    _have || return 0
    _o=$(ext.perl.parse -u '2023-11-14 22:13:20' '%Y-%m-%d %H:%M:%S'); _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1700000000 "$_o"
}

# Text that does not match is status 1 (perl's Time::Piece tolerates trailing text and normalizes Feb 30).
test_text_that_does_not_match() {
    _have || return 0
    v=stale
    ext.perl.parse x '%Y-%m-%d' v; assert_eq 1 "$?"
    assert_empty "$v"
    ext.perl.parse '2023-13-01' '%Y-%m-%d' v; assert_eq 1 "$?"
}

test_the_arguments_reach_perl_in_the_environment() {
    _stub_tool perl "echo \"\$TPP_S|\$TPP_F|\$TPP_U\" > '$TEST_DIR/env'; echo 1234567890"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.perl.parse -u '2023 $x `y`' '%Y $f' v; _rc=$?
    ext.perl.parse 'a' 'b' w
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1234567890 "$v"
    assert_eq 'a|b|0' "$(cat "$TEST_DIR/env")"
}

test_bad_variable_name_or_argument_count() {
    ext.perl.parse a b 1bad; assert_eq 2 "$?"
    ext.perl.parse a; assert_eq 2 "$?"
    ext.perl.parse; assert_eq 2 "$?"
}

test_failing_tool() {
    _stub_tool perl 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.perl.parse -u '2023-11-14' '%Y-%m-%d' v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_missing_tool() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.perl.parse -u '2023-11-14' '%Y-%m-%d' v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    assert_perf 60000 20 "ext.perl.parse -u '2023-11-14' '%Y-%m-%d' t"
}
