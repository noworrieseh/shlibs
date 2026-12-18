# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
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
    data.array.global parts
    str.split 'a,,b c,' , parts
    data.array.length parts n;  assert_eq 4 "$n"
    data.array.get parts 0 v;   assert_eq a "$v"
    data.array.get parts 1 v;   assert_eq '' "$v"
    data.array.get parts 2 v;   assert_eq 'b c' "$v"
    data.array.get parts 3 v;   assert_eq '' "$v"
}
test_into_an_array_replaces_it() {
    data.array.global parts
    str.split 'a,b,c' , parts
    str.split 'x' , parts
    data.array.length parts n;  assert_eq 1 "$n"
}
test_parts_may_hold_newlines_in_an_array() {
    data.array.local parts
    str.split "a
b,c" , parts
    data.array.get parts 0 v;   assert_eq "a
b" "$v"
}
test_bad_array_name() { assert_rc 2 "str.split a , 'bad name'"; }

# ---- performance ------------------------------------------------------------

# ---- strings longer than 512 characters (the linear paths of the default) ---------------------

__t_long() {   # __t_long DELIMITER N: items item0 .. item<N-1> joined with DELIMITER, in L
    L=item0; __t_i=1
    while [ "$__t_i" -lt "$2" ]; do L="$L$1item$__t_i"; __t_i=$((__t_i + 1)); done
}

__t_check_long() {   # __t_check_long DELIMITER N: str.split gives the N items back
    data.array.isarray P || data.array.global P
    __t_long "$1" "$2"
    str.split "$L" "$1" P
    data.array.length P n; assert_eq "$2" "$n"
    data.array.get P 0 v; assert_eq item0 "$v"
    data.array.get P $(($2 / 2)) v; assert_eq "item$(($2 / 2))" "$v"
    data.array.get P -1 v; assert_eq "item$(($2 - 1))" "$v"
}

test_long_single_character() { __t_check_long , 300; __t_check_long '*' 300; __t_check_long '\' 300; }
test_long_multi_character() { __t_check_long '::' 300; __t_check_long ' ,' 300; __t_check_long ', ' 300; }
test_long_newline() {
    nl='
'
    __t_check_long "$nl" 300
    __t_check_long "$nl:" 300
}
test_long_spaces_only() { __t_check_long ' ' 300; __t_check_long '  ' 300; }

test_long_empty_parts_and_overlaps() {
    data.array.global P
    __t_long , 200
    str.split ",$L,,a:::b" , P
    data.array.length P n; assert_eq 203 "$n"     # "", item0 .. item199, "", "a:::b"
    data.array.get P 0 v; assert_empty "$v"
    data.array.get P -2 v; assert_empty "$v"
    data.array.get P -1 v; assert_eq 'a:::b' "$v"
    __t_long '::' 200
    str.split "$L:::x::" '::' P
    data.array.get P -2 v; assert_eq ':x' "$v" "left to right: a:::b is a, :b"
    data.array.get P -1 v; assert_empty "$v"
}

test_long_printed() {
    __t_long , 300
    run 'str.split "$L" ,'
    assert_eq 300 "$(printf '%s\n' "$OUTL" | wc -l | tr -d ' ')"
}

test_long_globs_are_not_expanded() {
    data.array.global P
    : > item1
    __t_long '*' 300
    str.split "$L*i*" , P
    data.array.get P 0 v
    assert_eq "$L*i*" "$v"
}

# Linear: 4000 parts of a 35 KB string (the old loop: 3.2 s in bash 5, 4.9 s in bash 3.2).
test_perf_long() {
    data.array.global P
    __t_long , 4000
    case $TEST_SHELL in
        dash) assert_perf 500000 3 'str.split "$L" , P' '4000 parts at ,' ;;     # 66 ms
        *) assert_perf 250000 3 'str.split "$L" , P' '4000 parts at ,' ;;      # 1-23 ms
    esac
    __t_long '::' 4000
    case $TEST_SHELL in
        dash) assert_perf 5000000 2 'str.split "$L" :: P' '4000 parts at ::' ;;  # 1.2 s
        *) assert_perf 2500000 2 'str.split "$L" :: P' '4000 parts at ::' ;;   # 0-0.5 s
    esac
}

test_perf() {
    data.array.global parts
    assert_perf 250 200 "str.split 'a,b,c,d' , parts"
}
