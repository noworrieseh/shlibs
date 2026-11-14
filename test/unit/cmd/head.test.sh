# import: cmd.head
. "$TEST_ROOT/test/unit/cmd/_file_fixtures.sh"

setup() { make_fixtures; }

test_default_matches_head() {
    for f in nl.txt nonl.txt empty.txt "'sp ace.txt'"; do
        same_out "head $f" "cmd.head $f"
    done
}

test_line_count() {
    for f in nl.txt nonl.txt "'sp ace.txt'"; do
        same_out "head -n 3 $f" "cmd.head -n 3 $f"
        same_out "head -n 100 $f" "cmd.head -n 100 $f"
    done
}

test_byte_count() {
    for f in nl.txt nonl.txt; do
        same_out "head -c 5 $f" "cmd.head -c 5 $f"
    done
}

test_output_variable() {
    cmd.head -n 2 -v hv nl.txt
    run "head -n 2 nl.txt"
    assert_eq "$OUT" "$hv"
}

test_missing_file_fails() {
    assert_rc 1 'cmd.head nosuch.txt'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 100 'cmd.head -n 3 -v v nl.txt'
}
