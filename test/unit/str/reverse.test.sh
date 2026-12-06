# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.reverse
# import: shlibs.compat

test_reverse() { assert_out cba "str.reverse abc"; assert_out "" "str.reverse ''"; assert_out a "str.reverse a"; }
test_special_characters() { assert_out ']?*[ ba' "str.reverse 'ab [*?]'"; }
test_output_variable() { str.reverse "a
b" v; assert_eq "b
a" "$v"; }
test_works_under_shlibs_compat() { f() { str.reverse 'a b' r; echo "$r"; }; assert_out 'b a' 'shlibs.compat f'; }
test_bad_output_variable_name() { assert_rc 2 "str.reverse a 'bad name'"; }

test_utf8_characters_stay_whole() {
    LC_ALL=en_US.UTF-8
    str.reverse 'aé€b' a; str.reverse '日本語' b
    unset LC_ALL
    assert_eq "b€éa 語本日" "$a $b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        zsh) _budget=100 _n=500 ;;   # about 18 us
        *) _budget=500 _n=500 ;;   # a loop over the characters: about 75 us
    esac
    assert_perf "$_budget" "$_n" "str.reverse 'hello world' v"
}
