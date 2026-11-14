# import: str.lstrip

test_removes_leading_match() { assert_out "hello" "str.lstrip xxhello xx"; }
test_only_the_start() { assert_out "helloxx" "str.lstrip xxhelloxx xx"; }
test_no_match_unchanged() { assert_out "hello" "str.lstrip hello zz"; }
test_glob_pattern() { assert_out "hello" "str.lstrip '   hello' '[ ]*[ ]'"; }

test_output_variable() { str.lstrip xxhello xx v; assert_eq hello "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.lstrip a a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'str.lstrip xxhello xx v'
}
