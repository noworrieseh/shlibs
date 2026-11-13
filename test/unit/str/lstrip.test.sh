# import: str.lstrip

test_removes_leading_match() { assert_out "hello" "str.lstrip xxhello xx"; }
test_only_the_start() { assert_out "helloxx" "str.lstrip xxhelloxx xx"; }
test_no_match_unchanged() { assert_out "hello" "str.lstrip hello zz"; }
test_glob_pattern() { assert_out "hello" "str.lstrip '   hello' '[ ]*[ ]'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'str.lstrip xxhello xx'
}
