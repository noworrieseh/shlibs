# import: ext.gnustat

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_fields_of_a_file() {
    ext.gnustat.avail || return 0
    printf 12345 > "$TEST_DIR/f"; chmod 640 "$TEST_DIR/f"
    ext.gnustat.size "$TEST_DIR/f" v; assert_eq 5 "$v"
    ext.gnustat.mode "$TEST_DIR/f" v; assert_eq 640 "$v"
    ext.gnustat.nlink "$TEST_DIR/f" v; assert_eq 1 "$v"
    ext.gnustat.owner_id "$TEST_DIR/f" v; assert_eq "$(id -u)" "$v"
    ext.gnustat.mtime "$TEST_DIR/f" v; assert_match "$v" '^[0-9]+$'
    ext.gnustat.atime "$TEST_DIR/f" v; assert_match "$v" '^[0-9]+$'
    ext.gnustat.ctime "$TEST_DIR/f" v; assert_match "$v" '^[0-9]+$'
    ext.gnustat.gid "$TEST_DIR/f" v; assert_match "$v" '^[0-9]+$'
}

test_no_such_file_is_3_and_outvar_cleared() {
    ext.gnustat.avail || return 0
    v=old
    ext.gnustat.size "$TEST_DIR/none" v; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$v"
}

test_missing_or_wrong_flavour_is_1() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; v=old
    ext.gnustat.size x v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$v"
}

test_an_unknown_field_is_status_2() {
    _stub_tool stat 'echo 1'
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_gnustat_stat_field colour x v; _rc=$?
    PATH=$_p
    assert_eq 2 "$_rc"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool stat 'echo started > "$0.ran"; echo 1'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.gnustat.size x v extra; _a=$?
    ext.gnustat.mode x 1bad; _b=$?
    __ext_gnustat_stat_field size x v extra extra2; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    [ ! -e "$TEST_DIR/bin/stat.ran" ] || fail "stat was started for a bad argument"
}

test_perf() {
    ext.gnustat.avail || return 0
    : > "$TEST_DIR/p"
    assert_perf 12000 30 'ext.gnustat.size "$TEST_DIR/p" v'
}
