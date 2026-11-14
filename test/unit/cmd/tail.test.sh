# import: cmd.tail
. "$TEST_ROOT/test/unit/cmd/_file_fixtures.sh"

setup() { make_fixtures; }

test_default_matches_tail() {
    for f in nl.txt nonl.txt empty.txt "'sp ace.txt'"; do
        same_out "tail $f" "cmd.tail $f"
    done
}

test_line_count() {
    for f in nl.txt nonl.txt "'sp ace.txt'"; do
        same_out "tail -n 3 $f" "cmd.tail -n 3 $f"
        same_out "tail -n 100 $f" "cmd.tail -n 100 $f"
    done
}

test_byte_count() {
    xfail_on "bash3 sh" "generic tail -c drops the final newline when the file ends with one"
    for f in nl.txt nonl.txt; do
        same_out "tail -c 5 $f" "cmd.tail -c 5 $f"
    done
}

test_missing_file_fails() {
    assert_rc 1 'cmd.tail nosuch.txt'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 50 'cmd.tail -n 3 -v v nl.txt'
}
