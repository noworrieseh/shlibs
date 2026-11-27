# import: ext.time.now

# The stubs say which tool answered and for which precision: date prints 1000000001 for sec,
# 1000000000001 for millis and 1000000000001000 for micro (both from the one +%s%N) (python3: ...2, perl: ...3).  PATH is
# limited to the stub directory while ext.time.now runs, and the functions are called directly (not
# through `run`, which needs cat); PATH is restored before any assertion.  ext.time.now_sec, now_millis
# and now_micro have their own test files.

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# _stub_all: all three tools answer, each with its own digit, for the precision asked.
_stub_all() {
    _stub_tool date 'case "$1" in +%s) echo 1000000001;; +%s%N) echo 1000000000001000000;; esac'
    _stub_tool python3 'case "$*" in *1000000*) echo 1000000000000002;; *1000*) echo 1000000000002;; *) echo 1000000002;; esac'
    _stub_tool perl 'case "$*" in *1000000*) echo 1000000000000003;; *1000*) echo 1000000000003;; *) echo 1000000003;; esac'
}

test_default_precision_is_sec() {
    run 'ext.time.now'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]{9,11}$'
}

test_each_precision_prints_a_number_of_its_size() {
    run 'ext.time.now sec';    assert_match "$OUTL" '^[0-9]{10}$'
    run 'ext.time.now millis'; assert_match "$OUTL" '^[0-9]{13}$'
    run 'ext.time.now micro';  assert_match "$OUTL" '^[0-9]{16}$'
}

test_precision_and_variable() {
    ext.time.now millis m
    ext.time.now sec s
    _d=$((s - m / 1000))
    [ "$_d" -ge 0 ] && [ "$_d" -le 2 ] || fail "ext.time.now millis says $m, sec says $s"
}

test_the_precision_picks_the_tool_function() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now sec a; ext.time.now millis b; ext.time.now micro c; ext.time.now '' d
    PATH=$_p
    assert_eq 1000000001 "$a"
    assert_eq 1000000000001 "$b"
    assert_eq 1000000000001000 "$c"
    assert_eq 1000000001 "$d"
}

test_a_tool_that_cannot_do_the_precision_passes_to_the_next() {
    # BSD date: %N is printed as a literal N for millis and micro, but sec works.
    _stub_tool date 'case "$1" in +%s) echo 1000000001;; *) echo 1000000000N;; esac'
    _stub_tool python3 'exit 1'
    _stub_tool perl 'case "$*" in *1000000*) echo 1000000000000003;; *1000*) echo 1000000000003;; *) echo 1000000003;; esac'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now sec a; _rca=$?
    ext.time.now millis b; _rcb=$?
    ext.time.now micro c; _rcc=$?
    PATH=$_p
    assert_eq 000 "$_rca$_rcb$_rcc"
    assert_eq 1000000001 "$a"
    assert_eq 1000000000003 "$b"
    assert_eq 1000000000000003 "$c"
}

test_printed_without_a_variable() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    _o=$(ext.time.now micro); _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000000001000 "$_o"
}

test_no_tool_available() {
    v=stale
    _p=$PATH; PATH=/nonexistent
    ext.time.now micro v; _rc=$?
    _o=$(ext.time.now micro)
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
    assert_empty "$_o"
}

test_bad_precision() {
    assert_rc 2 'ext.time.now minutes'
    assert_rc 2 'ext.time.now MILLIS v'
    assert_rc 2 'ext.time.now nano v'
}

test_bad_variable_name() {
    assert_rc 2 'ext.time.now sec 1bad'
    assert_rc 2 'ext.time.now micro "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 25000 20 'ext.time.now sec t'   # the avail check, then one date process
}
