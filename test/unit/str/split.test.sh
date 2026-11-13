# import: str.split

test_splits_on_a_delimiter() {
    xfail_on "zsh" "uses read -a and an unquoted array, which differ in zsh"
    run "str.split 'a,b,c' ','"
    assert_eq "a
b
c" "$OUTL"
}

test_no_delimiter_gives_one_item() { xfail_on "zsh" "uses read -a and an unquoted array, which differ in zsh"; assert_out "abc" "str.split abc ,"; }

test_multi_character_delimiter() {
    xfail_on "zsh" "uses read -a and an unquoted array, which differ in zsh"
    run "str.split 'a::b::c' '::'"
    assert_eq "a
b
c" "$OUTL"
}
