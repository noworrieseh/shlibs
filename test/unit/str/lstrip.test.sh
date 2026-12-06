# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.len
# import: str.sub
# import: str.lstrip

test_removes_leading_match() { assert_out "hello" "str.lstrip xxhello xx"; }
test_only_the_start() { assert_out "helloxx" "str.lstrip xxhelloxx xx"; }
test_no_match_unchanged() { assert_out "hello" "str.lstrip hello zz"; }
test_glob_pattern() { assert_out "hello" "str.lstrip '   hello' '[ ]*[ ]'"; }

test_output_variable() { str.lstrip xxhello xx v; assert_eq hello "$v"; }
test_bad_output_variable_name() { assert_rc 2 "str.lstrip a a 'bad name'"; }

test_utf8_question_mark_is_one_character() {
    LC_ALL=en_US.UTF-8
    str.lstrip '日本語テキスト' '??' a; str.lstrip 'éab' '?' b; str.lstrip 'éüa' '[éü]?' c
    unset LC_ALL
    assert_eq "語テキスト ab a" "$a $b $c"
}
# more different characters than the 128 high bytes dash could map one to one
test_utf8_many_different_characters() {
    local s='' i=0 cp
    while [ $i -lt 200 ]; do
        cp=$((0x4E00 + i))
        s=$s$(printf "\\$(printf %o $((0xE0 | (cp >> 12))))\\$(printf %o $((0x80 | ((cp >> 6) & 63))))\\$(printf %o $((0x80 | (cp & 63))))")
        i=$((i + 1))
    done
    LC_ALL=en_US.UTF-8
    str.lstrip "$s" '??' a; str.len "$a" n; str.sub "$s" 2 '' b
    unset LC_ALL
    assert_eq 198 "$n"
    assert_eq "$b" "$a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'str.lstrip xxhello xx v'
}
