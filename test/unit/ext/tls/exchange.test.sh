# import: ext.tls.exchange
# import: ext.tls.exchangebg
# import: ext.tls.connect

test_no_client_is_status_3() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; v=old
    ext.tls.exchange a b c -k h 1; _a=$?
    ext.tls.exchangebg _pid a b c -k h 1; _b=$?
    ext.tls.connect v -k h 1; _c=$?
    PATH=$_p
    assert_eq 333 "$_a$_b$_c"; assert_eq '' "$v"
}

test_a_failing_client_is_status_1_and_bad_arguments_2() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\ncase "$2" in -help) exit 0 ;; esac\nexit 4\n' > "$TEST_DIR/bin/openssl"; chmod +x "$TEST_DIR/bin/openssl"
    : > "$TEST_DIR/rq"; __ext_openssl_caps=
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -k h 1; _a=$?
    ext.tls.exchange a b; _b=$?
    ext.tls.exchangebg 'bad name' a b c h 1; _c=$?
    ext.tls.connect v h; _d=$?
    PATH=$_p; __ext_openssl_caps=
    assert_eq 1222 "$_a$_b$_c$_d"
}

test_connect_gives_1_for_a_client_that_cannot_check_the_name() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\nexit 0\n' > "$TEST_DIR/bin/openssl"; chmod +x "$TEST_DIR/bin/openssl"
    __ext_openssl_caps=; _p=$PATH; PATH=$TEST_DIR/bin:$_p; v=old
    ext.tls.connect v h 1; _rc=$?
    PATH=$_p; __ext_openssl_caps=
    assert_eq 1 "$_rc"; assert_eq '' "$v"
}

test_perf() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\ncase "$2" in -help) echo " -verify_hostname"; exit 0 ;; esac\ncat\n' > "$TEST_DIR/bin/openssl"; chmod +x "$TEST_DIR/bin/openssl"
    : > "$TEST_DIR/rq"; __ext_openssl_caps=
    PATH=$TEST_DIR/bin:$PATH
    assert_perf 16000 30 'ext.tls.exchange "$TEST_DIR/rq" "$TEST_DIR/rs" "$TEST_DIR/ef" -k h 1'
}
