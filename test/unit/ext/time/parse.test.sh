# import: ext.time.parse

# perl is the only provider; the stub prints 22 so the hand-over can be seen.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_parses_with_the_real_tool() {
    ext.time.parse -u '2023-11-14 22:13:20' '%Y-%m-%d %H:%M:%S' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1700000000 "$v"
    _o=$(ext.time.parse -u '2023-11-14 22:13:20' '%Y-%m-%d %H:%M:%S')
    assert_eq 1700000000 "$_o"
}

test_text_that_does_not_match() {
    v=stale
    ext.time.parse x '%Y-%m-%d' v; _rc=$?
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_perl_is_the_provider_and_python3_and_date_are_not_used() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 99"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 22"
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 33"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.parse '2023-11-14' '%Y-%m-%d' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 22 "$v"
    assert_no_file "$TEST_DIR/date.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

test_perl_fails_or_is_missing() {
    _stub_tool perl 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.parse '2023-11-14' '%Y-%m-%d' v; _a=$?
    PATH=/nonexistent
    v=stale
    ext.time.parse '2023-11-14' '%Y-%m-%d' v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"
    assert_empty "$v"
}

test_bad_arguments_start_no_process() {
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 22"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.parse '2023-11-14' '%Y-%m-%d' 1bad; _a=$?
    ext.time.parse '2023-11-14'; _b=$?
    ext.time.parse -u '2023-11-14'; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    assert_no_file "$TEST_DIR/perl.ran"
}

# ---- performance ------------------------------------------------------------

# one perl process (about 12 ms on macOS, 7 ms on Linux)
test_perf() {
    assert_perf 60000 20 "ext.time.parse -u '2023-11-14' %Y-%m-%d t"
}
