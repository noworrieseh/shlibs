# import: str.urlencode

test_space_and_reserved_characters() { xfail_on "zsh" "relies on $_ and arithmetic substring syntax that differs in zsh"; assert_out "a%20b%26c%3Dd" "str.urlencode 'a b&c=d'"; }
test_unreserved_characters_kept() { xfail_on "zsh" "relies on $_ and arithmetic substring syntax that differs in zsh"; assert_out "A-z_0.9~" "str.urlencode 'A-z_0.9~'"; }
test_empty() { assert_out "" "str.urlencode ''"; }
