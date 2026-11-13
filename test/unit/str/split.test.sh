# import: str.split

test_splits_on_a_delimiter() {
    run "str.split 'a,b,c' ','"
    assert_eq "a
b
c" "$OUTL"
}

test_no_delimiter_gives_one_item() { assert_out "abc" "str.split abc ,"; }

test_multi_character_delimiter() {
    run "str.split 'a::b::c' '::'"
    assert_eq "a
b
c" "$OUTL"
}

test_empty_parts_are_kept() {
    run "str.split 'a,,b' ','"
    assert_eq "a

b
" "$OUT"
}

test_a_trailing_delimiter_gives_a_trailing_empty_part() {
    run "str.split 'a,b,' ','"
    assert_eq "a
b

" "$OUT"
}

test_delimiter_is_literal_text_not_a_pattern() {
    run "str.split 'a.b*c' '.'"
    assert_eq "a
b*c" "$OUTL"
    run "str.split 'x*y' '*'"
    assert_eq "x
y" "$OUTL"
}

test_empty_delimiter_gives_the_whole_string() { assert_out "abc" "str.split abc ''"; }
test_empty_string_gives_one_empty_part() { assert_out "" "str.split '' ,"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 200 "str.split 'a,b,c,d' ,"
}
