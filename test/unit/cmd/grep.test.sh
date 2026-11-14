# import: cmd.grep
. "$TEST_ROOT/test/unit/cmd/_file_fixtures.sh"

setup() { make_fixtures; }

test_fixed_string() {
    same_out "grep -F foo g.txt" "cmd.grep -F foo g.txt"
}

test_ignore_case() {
    same_out "grep -F -i foo g.txt" "cmd.grep -F -i foo g.txt"
}

test_regex() {
    same_out "grep -E 'o+\.b' g.txt" "cmd.grep 'o+\.b' g.txt"
}

test_regex_ignore_case() {
    same_out "grep -E -i 'FOO\.B' g.txt" "cmd.grep -i 'FOO\.B' g.txt"
}

test_line_numbers() {
    same_out "grep -F -n foo g.txt" "cmd.grep -F -n foo g.txt"
}

test_ignore_case_with_line_numbers() {
    same_out "grep -F -i -n foo g.txt" "cmd.grep -F -i -n foo g.txt"
}

test_count() {
    same_out "grep -F -c foo g.txt" "cmd.grep -F -c foo g.txt"
}

test_invert() {
    same_out "grep -F -v foo g.txt" "cmd.grep -F -V foo g.txt"
}

test_quiet_status() {
    assert_rc 0 'cmd.grep -q foo g.txt'
    assert_rc 1 'cmd.grep -q zzz g.txt'
}

test_no_match_status() {
    assert_rc 1 'cmd.grep -F zzz g.txt'
}

test_fixed_string_treats_dot_literally() {
    assert_rc 0 "cmd.grep -F 'foo.bar' g.txt"
    assert_rc 1 "cmd.grep -F 'fooxbar' g.txt"
}

test_reads_standard_input() {
    same_out "grep -F foo < g.txt" "cmd.grep -F foo < g.txt"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash3|sh) _budget=10000 ;;  # no native version: runs grep (about 2.4 ms on macOS)
        *) _budget=500 ;;
    esac
    assert_perf "$_budget" 50 'cmd.grep -v v foo g.txt'
}
