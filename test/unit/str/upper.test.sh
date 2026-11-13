# import: str.upper

test_uppercases() { xfail_on "bash3 zsh" "uses case-conversion expansions, which needs bash 4+"; assert_out "HELLO WORLD" "str.upper 'HeLLo world'"; }
test_already_upper() { xfail_on "bash3 zsh" "uses case-conversion expansions, which needs bash 4+"; assert_out "ABC" "str.upper ABC"; }
test_empty() { xfail_on "bash3" "uses case-conversion expansions, which crash bash 3"; assert_out "" "str.upper ''"; }
test_digits_and_punctuation_unchanged() { xfail_on "bash3 zsh" "uses case-conversion expansions, which needs bash 4+"; assert_out "A1-B_2" "str.upper 'a1-b_2'"; }
