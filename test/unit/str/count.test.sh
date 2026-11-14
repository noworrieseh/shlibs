# import: str.count

test_count() { assert_out 3 "str.count a-b-c-d -"; assert_out 0 "str.count abc z"; assert_out 2 "str.count abab ab"; }
test_non_overlapping() { assert_out 2 "str.count aaaa aa"; assert_out 1 "str.count aaa aa"; }
test_empty_sub_counts_the_gaps() { assert_out 4 "str.count abc ''"; assert_out 1 "str.count '' ''"; }
test_sub_is_literal() { assert_out 1 "str.count 'a*b' '*'"; assert_out 0 "str.count abc '?'"; }
test_output_variable() { str.count a,b,c , v; assert_eq 2 "$v"; }
test_bad_arguments() { assert_rc 2 "str.count a"; assert_rc 2 "str.count a a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 30 us
    assert_perf 250 500 "str.count a-b-c-d - v"
}
