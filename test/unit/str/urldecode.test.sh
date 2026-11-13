# import: str.urldecode

test_decodes_percent_escapes() { xfail_on "zsh" "relies on $_ and ${var//%/\\x} behaviour that differs in zsh"; assert_out "a b&c=d" "str.urldecode 'a%20b%26c%3Dd'"; }
test_plus_is_a_space() { xfail_on "zsh" "relies on $_ and ${var//%/\\x} behaviour that differs in zsh"; assert_out "a b" "str.urldecode 'a+b'"; }
test_plain_text_unchanged() { xfail_on "zsh" "relies on $_ and ${var//%/\\x} behaviour that differs in zsh"; assert_out "abc" "str.urldecode abc"; }
