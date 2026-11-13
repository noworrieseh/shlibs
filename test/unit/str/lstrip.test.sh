# import: str.lstrip

test_removes_leading_match() { assert_out "hello" "str.lstrip xxhello xx"; }
test_only_the_start() { assert_out "helloxx" "str.lstrip xxhelloxx xx"; }
test_no_match_unchanged() { assert_out "hello" "str.lstrip hello zz"; }
test_glob_pattern() { xfail_on "zsh" "zsh does not treat an unquoted $2 in ${1##$2} as a glob pattern"; assert_out "hello" "str.lstrip '   hello' '[ ]*[ ]'"; }
