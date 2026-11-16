# import: str.split
# import: data.array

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

test_into_an_array() {
    str.split 'a,,b c,' , parts
    data.array.length parts n;  assert_eq 4 "$n"
    data.array.get parts 0 v;   assert_eq a "$v"
    data.array.get parts 1 v;   assert_eq '' "$v"
    data.array.get parts 2 v;   assert_eq 'b c' "$v"
    data.array.get parts 3 v;   assert_eq '' "$v"
}
test_into_an_array_replaces_it() {
    str.split 'a,b,c' , parts
    str.split 'x' , parts
    data.array.length parts n;  assert_eq 1 "$n"
}
test_parts_may_hold_newlines_in_an_array() {
    str.split "a
b,c" , parts
    data.array.get parts 0 v;   assert_eq "a
b" "$v"
}
test_bad_array_name() { assert_rc 2 "str.split a , 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 200 "str.split 'a,b,c,d' , parts"
}
