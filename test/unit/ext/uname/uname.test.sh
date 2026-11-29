# import: ext.uname.uname

test_each_flag_matches_uname() {
    for _f in s m n r; do
        ext.uname.uname "$_f" v; _rc=$?
        assert_eq 0 "$_rc"
        assert_eq "$(uname -$_f)" "$v"
    done
}

test_status_1_and_outvar_cleared_when_missing_or_silent() {
    mkdir -p "$TEST_DIR/empty" "$TEST_DIR/bin"; printf '#!/bin/sh\nexit 1\n' > "$TEST_DIR/bin/uname"; chmod +x "$TEST_DIR/bin/uname"
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.uname.uname s v; _a=$?
    PATH=$TEST_DIR/bin; v=old; ext.uname.uname s v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.uname.uname s; _a=$?
    ext.uname.uname s v x; _b=$?
    assert_eq 22 "$_a$_b"
}

test_perf() {
    assert_perf 12000 30 'ext.uname.uname m t'
}
