# import: ext.getconf.cpus

test_a_positive_number() {
    ext.getconf.cpus v; _rc=$?
    assert_eq 0 "$_rc"; assert_match "$v" '^[1-9][0-9]*$'
}

test_status_1_when_missing_or_not_positive() {
    mkdir -p "$TEST_DIR/empty" "$TEST_DIR/bin"; printf '#!/bin/sh\necho 0\n' > "$TEST_DIR/bin/getconf"; chmod +x "$TEST_DIR/bin/getconf"
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.getconf.cpus v; _a=$?
    PATH=$TEST_DIR/bin; v=old; ext.getconf.cpus v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.getconf.cpus; _a=$?
    assert_eq 2 "$_a"
}

test_perf() {
    assert_perf 12000 30 'ext.getconf.cpus t'
}
