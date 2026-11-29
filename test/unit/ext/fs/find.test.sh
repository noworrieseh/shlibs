# import: ext.fs.find

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_lists_what_find_lists() {
    mkdir -p "$TEST_DIR/t/s"; : > "$TEST_DIR/t/a"; : > "$TEST_DIR/t/s/b"
    _o=$(ext.fs.find "$TEST_DIR/t" -type f | sort | tr '\n' ' ')
    assert_eq "$TEST_DIR/t/a $TEST_DIR/t/s/b " "$_o"
}

test_print0_keeps_names_whole() {
    mkdir -p "$TEST_DIR/t"; : > "$TEST_DIR/t/a b"
    _n=$(ext.fs.find "$TEST_DIR/t" -type f -print0 | tr '\0' '\n' | wc -l | tr -d ' ')
    assert_eq 1 "$_n"
}

test_a_missing_directory_is_status_1_or_more() {
    ext.fs.find "$TEST_DIR/none" 2>/dev/null; _rc=$?
    [ "$_rc" -ge 1 ] && [ "$_rc" -ne 2 ] || [ "$_rc" = 1 ] || fail "status $_rc"
}

test_status_2_and_no_process_for_no_argument() {
    _stub_tool find 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.find; _a=$?
    PATH=$_p
    assert_eq 2 "$_a"
    ! _ran find || fail "find was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    mkdir -p "$TEST_DIR/t"
    assert_perf 12000 30 'ext.fs.find "$TEST_DIR/t" -type f >/dev/null'
}
