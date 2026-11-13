# import: str.trimquotes

test_removes_single_and_double_quotes() { assert_out "its q" "str.trimquotes \"it's \\\"q\\\"\""; }
test_no_quotes_unchanged() { assert_out "abc" "str.trimquotes abc"; }
