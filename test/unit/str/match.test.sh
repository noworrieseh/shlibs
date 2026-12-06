# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.match

test_glob_must_match_the_whole_string() {
    assert_ok "str.match fs.file.txt '*.txt'"
    assert_fails "str.match fs.file.txt.bak '*.txt'"
    assert_ok "str.match abc 'a?c'"
    assert_ok "str.match b '[abc]'"
    assert_fails "str.match d '[abc]'"
    assert_ok "str.match d '[!abc]'"
}
test_literal_text() { assert_ok "str.match abc abc"; assert_fails "str.match abc ab"; }
test_empty() { assert_ok "str.match '' ''"; assert_ok "str.match '' '*'"; assert_fails "str.match a ''"; }
test_escaped_characters_are_literal() { assert_ok "str.match 'a*' 'a\\*'"; assert_fails "str.match ab 'a\\*'"; }
test_wrong_number_of_arguments() { assert_rc 2 "str.match a"; }

test_utf8_question_mark_is_one_character() {
    LC_ALL=en_US.UTF-8
    str.match 'éü€' '???'; a=$?; str.match 'éü€' '??'; b=$?; str.match 'éü€' '[éa]*'; c=$?
    str.match 'éü€' '[!a]??'; d=$?; str.match 'éü€' '?ü?'; e=$?
    unset LC_ALL
    assert_eq "0 1 0 0 0" "$a $b $c $d $e"
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 50 500 "str.match fs.file.txt '*.txt'"; }
