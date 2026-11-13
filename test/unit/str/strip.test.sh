# import: str.strip

test_removes_first_occurrence_only() { assert_out "ab-c" "str.strip a-b-c -"; }
test_no_match_unchanged() { assert_out "abc" "str.strip abc -"; }
