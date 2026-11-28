# import: ext.tcp.avail

_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_none_installed() {
    _p=$PATH; PATH=/nonexistent
    ext.tcp.avail; _a=$?
    ext.tcp.avail -H; _b=$?
    ext.tcp.avail -T socat; _c=$?
    PATH=$_p
    assert_eq 111 "$_a$_b$_c"
}

test_any_one_tool_is_enough() {
    for _t in nc ncat socat; do
        rm -rf "$TEST_DIR/bin"
        _stub_tool "$_t" 'exit 0'
        _p=$PATH; PATH=$TEST_DIR/bin
        ext.tcp.avail; _a=$?
        PATH=$_p
        assert_eq 0 "$_a" "$_t"
    done
}

test_netcat_counts_as_nc() {
    _stub_tool netcat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.avail; _a=$?
    ext.tcp.avail -T nc; _b=$?
    PATH=$_p
    assert_eq 00 "$_a$_b"
}

test_the_named_tool_only() {
    _stub_tool ncat 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tcp.avail -T ncat; _a=$?
    ext.tcp.avail -T socat; _b=$?
    ext.tcp.avail -T nc; _c=$?
    PATH=$_p
    assert_eq 011 "$_a$_b$_c"
}

test_bad_arguments_are_status_2() {
    ext.tcp.avail -T telnet; _a=$?
    ext.tcp.avail -z; _b=$?
    ext.tcp.avail extra; _c=$?
    assert_eq 222 "$_a$_b$_c"
}

test_prints_nothing() {
    run 'ext.tcp.avail'
    assert_empty "$OUT"
    assert_empty "$ERR"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'ext.tcp.avail'
}
