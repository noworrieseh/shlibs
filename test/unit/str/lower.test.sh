# import: str.lower

test_lowercases() { xfail_on "bash3 zsh" "uses case-conversion expansions, which needs bash 4+"; assert_out "hello world" "str.lower 'HeLLo WORLD'"; }
test_already_lower() { xfail_on "bash3 zsh" "uses case-conversion expansions, which needs bash 4+"; assert_out "abc" "str.lower abc"; }
test_empty() { xfail_on "bash3" "uses case-conversion expansions, which crash bash 3"; assert_out "" "str.lower ''"; }
test_digits_and_punctuation_unchanged() { xfail_on "bash3 zsh" "uses case-conversion expansions, which needs bash 4+"; assert_out "a1-b_2" "str.lower 'A1-B_2'"; }
