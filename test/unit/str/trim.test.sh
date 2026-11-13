# import: str.trim

test_trims_both_ends() { assert_out "a b" "str.trim '   a b  '"; }
test_tabs_and_newlines() { assert_out "x" "str.trim \"\$(printf '\\t x \\n')\""; }
test_nothing_to_trim() { assert_out "abc" "str.trim abc"; }
test_all_whitespace() { assert_out "" "str.trim '    '"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 "str.trim '   a b  '"
}
