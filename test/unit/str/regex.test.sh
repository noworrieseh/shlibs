# import: str.regex

test_prints_the_first_group() { xfail_on "zsh" "uses BASH_REMATCH, which zsh does not set"; assert_out "123" "str.regex abc123 '([0-9]+)'"; }
test_no_match_fails() { assert_rc 1 "str.regex abc '([0-9]+)'"; }
test_group_inside_text() { xfail_on "zsh" "uses BASH_REMATCH, which zsh does not set"; assert_out "world" "str.regex 'hello world!' 'hello ([a-z]+)'"; }
