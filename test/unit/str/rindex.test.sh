# import: str.rindex

test_last_position() { assert_out 3 "str.rindex hello l"; assert_out 4 "str.rindex abcab b"; assert_out 0 "str.rindex hello h"; }
test_empty_sub_is_at_the_end() { assert_out 3 "str.rindex abc ''"; }
test_not_found() { v=x; str.rindex abc z v; assert_eq 1 $?; assert_eq '' "$v"; }
test_sub_is_literal() { assert_out 3 "str.rindex 'a*b*' '*'"; }
test_bad_arguments() { assert_rc 2 "str.rindex a"; assert_rc 2 "str.rindex a a 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 20 us
    assert_perf 100 500 "str.rindex hello l v"
}
