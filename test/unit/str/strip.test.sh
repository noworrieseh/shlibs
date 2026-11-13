# import: str.strip

test_removes_first_occurrence_only() { assert_out "ab-c" "str.strip a-b-c -"; }
test_no_match_unchanged() { assert_out "abc" "str.strip abc -"; }

test_only_the_first_match_is_removed() { assert_out "ab-c" "str.strip 'a-b-c' '-'"; }
test_glob_pattern_removes_the_longest_match() { assert_out "abc" "str.strip 'abc123def' '[0-9]*'"; }
test_no_match_unchanged() { assert_out "abc" "str.strip abc z"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'str.strip a-b-c -'
}
