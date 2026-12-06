# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.sub
# import: shlibs.compat

test_start_and_length() { assert_out bcd "str.sub abcdef 1 3"; assert_out abc "str.sub abcdef 0 3"; }
test_empty_length_runs_to_the_end() { assert_out cdef "str.sub abcdef 2 ''"; }
test_negative_start_counts_from_the_end() { assert_out ef "str.sub abcdef -2 ''"; assert_out e "str.sub abcdef -2 1"; }
test_negative_length_stops_before_the_end() { assert_out bcd "str.sub abcdef 1 -2"; assert_out "" "str.sub abcdef 4 -3"; }
test_out_of_range_is_clamped() {
    assert_out "" "str.sub abc 5 2"
    assert_out abc "str.sub abc -10 ''"
    assert_out bc "str.sub abc 1 100"
    assert_out "" "str.sub '' 0 1"
    assert_out "" "str.sub abc 1 0"
}
test_leading_zeros_are_decimal() { assert_out i "str.sub abcdefghij 08 1"; }
test_glob_characters_in_the_string() { assert_out '*?[' "str.sub 'a*?[b' 1 3"; }
test_long_offsets() {
    s=0123456789012345678901234567890123456789
    str.sub "$s" 37 2 v; assert_eq 78 "$v"
}
test_output_variable() { str.sub abcdef 1 3 v; assert_eq bcd "$v"; }
test_bad_arguments() {
    assert_rc 2 "str.sub abc 1"
    assert_rc 2 "str.sub abc x 1"
    assert_rc 2 "str.sub abc 1 1.5"
    assert_rc 2 "str.sub abc 1 1 'bad name'"
}
test_works_under_shlibs_compat() {
    f() { str.sub abcdef 2 2 r; echo "$r"; }
    assert_out cd 'shlibs.compat f'
}

test_utf8_positions_are_characters() {
    LC_ALL=en_US.UTF-8
    str.sub 'héllo wörld €' 1 4 a; str.sub 'héllo wörld €' -1 1 b; str.sub '日本語テキスト' 2 3 c
    str.sub 'é€ü' -2 '' d; str.sub 'é€ü' 1 -1 e; str.sub 'é€ü' 9 2 f
    unset LC_ALL
    assert_eq "éllo|€|語テキ|€ü|€|" "$a|$b|$c|$d|$e|$f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=500 _n=500 ;;   # pattern of ? built by doubling: about 100 us
        *) _budget=250 _n=500 ;;   # about 55 us
    esac
    assert_perf "$_budget" "$_n" "str.sub abcdefghij 3 4 v"
}
