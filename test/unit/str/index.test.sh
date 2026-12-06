# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.index

test_first_position() { assert_out 2 "str.index hello l"; assert_out 0 "str.index hello he"; assert_out 4 "str.index hello o"; }
test_empty_sub_is_at_0() { assert_out 0 "str.index abc ''"; }
test_not_found() { v=x; str.index abc z v; assert_eq 1 $?; assert_eq '' "$v"; }
test_sub_is_literal() { assert_out 1 "str.index 'a*b' '*'"; assert_rc 1 "str.index abc '?'"; }
test_bad_arguments() { assert_rc 2 "str.index a"; assert_rc 2 "str.index a a 'bad name'"; assert_rc 2 "str.index a z 'bad name'"; }

test_utf8_position_is_in_characters() {
    LC_ALL=en_US.UTF-8
    str.index 'héllo wörld €' 'wö' a; str.index '日本語テキスト' 'テ' b
    unset LC_ALL
    assert_eq "6 3" "$a $b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # about 20 us
    assert_perf 100 500 "str.index hello l v"
}
