# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.field

test_fields() { assert_out a "str.field a,b,c , 1"; assert_out b "str.field a,b,c , 2"; assert_out c "str.field a,b,c , 3"; }
test_empty_fields() { assert_out "" "str.field a,,c , 2"; assert_out c "str.field a,,c , 3"; assert_out "" "str.field 'a,' , 2"; }
test_multi_character_delimiter() { assert_out "b c" "str.field 'a::b c::d' :: 2"; }
test_delimiter_is_literal() { assert_out b "str.field 'a*b*c' '*' 2"; }
test_too_few_fields() { v=x; str.field a,b , 3 v; assert_eq 1 $?; assert_eq "" "$v"; }
test_whole_string_when_there_is_no_delimiter() { assert_out abc "str.field abc , 1"; }
test_bad_arguments() {
    assert_rc 2 "str.field a ,"
    assert_rc 2 "str.field a '' 1"
    assert_rc 2 "str.field a , 0"
    assert_rc 2 "str.field a , x"
    assert_rc 2 "str.field a , 1 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 60 us; grows with N
    assert_perf 500 500 "str.field root:x:0:0:root:/root:/bin/sh : 6 v"
}
