# import: ext.cp.avail

test_found_when_on_path() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\n' > "$TEST_DIR/bin/cp"; chmod +x "$TEST_DIR/bin/cp"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.cp.avail; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
}

test_missing_is_status_1() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.cp.avail; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_perf() {
    assert_perf 3000 30 'ext.cp.avail'
}
