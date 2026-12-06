# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.rstrip

test_removes_trailing_match() { assert_out "hello" "str.rstrip hello.txt .txt"; }
test_only_the_end() { assert_out ".txthello" "str.rstrip .txthello.txt .txt"; }
test_no_match_unchanged() { assert_out "hello" "str.rstrip hello zz"; }

test_output_variable() { str.rstrip hello.txt .txt v; assert_eq hello "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.rstrip a a 'bad name'"; }

test_utf8_question_mark_is_one_character() {
    LC_ALL=en_US.UTF-8
    str.rstrip '日本語テキスト' '???' a; str.rstrip 'abé' '?' b
    unset LC_ALL
    assert_eq "日本語テ ab" "$a $b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'str.rstrip hello.txt .txt v'
}
