# import: str.rstrip

test_removes_trailing_match() { assert_out "hello" "str.rstrip hello.txt .txt"; }
test_only_the_end() { assert_out ".txthello" "str.rstrip .txthello.txt .txt"; }
test_no_match_unchanged() { assert_out "hello" "str.rstrip hello zz"; }

test_output_variable() { str.rstrip hello.txt .txt v; assert_eq hello "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.rstrip a a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'str.rstrip hello.txt .txt v'
}
