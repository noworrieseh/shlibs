# import: str.stripall

test_removes_every_occurrence() { assert_out "abc" "str.stripall a-b-c -"; }
test_no_match_unchanged() { assert_out "abc" "str.stripall abc -"; }

test_every_match_is_removed() { assert_out "abc" "str.stripall 'a-b-c' '-'"; }
test_glob_pattern() { assert_out "abc" "str.stripall 'a1b22c333' '[0-9]'"; }
test_no_match_unchanged() { assert_out "abc" "str.stripall abc z"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'str.stripall a-b-c -'
}
