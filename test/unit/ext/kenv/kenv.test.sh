# import: ext.kenv.kenv

test_the_value() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\necho Maker\n' > "$TEST_DIR/bin/kenv"; chmod +x "$TEST_DIR/bin/kenv"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.kenv.kenv smbios.system.maker v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"; assert_eq Maker "$v"
}

test_status_1_when_missing_and_3_when_the_name_is_not_set() {
    mkdir -p "$TEST_DIR/empty" "$TEST_DIR/bin"; printf '#!/bin/sh\nexit 1\n' > "$TEST_DIR/bin/kenv"; chmod +x "$TEST_DIR/bin/kenv"
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.kenv.kenv x v; _a=$?
    PATH=$TEST_DIR/bin:$_p; v=old; ext.kenv.kenv x v; _b=$?
    PATH=$_p
    assert_eq 13 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.kenv.kenv x; _a=$?
    assert_eq 2 "$_a"
}

test_perf() {
    assert_perf 12000 30 'ext.kenv.kenv smbios.x t'
}
