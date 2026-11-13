# import: str.stripall

test_removes_every_occurrence() { assert_out "abc" "str.stripall a-b-c -"; }
test_no_match_unchanged() { assert_out "abc" "str.stripall abc -"; }
