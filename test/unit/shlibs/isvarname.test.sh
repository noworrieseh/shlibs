# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.isvarname

test_valid_names() {
    for _n in a A _ _a a1 a_b ABC_123 __data_map_x x9_; do
        assert_ok 'shlibs.isvarname "$_n"' "[$_n]"
    done
}

test_invalid_names() {
    for _n in '' 1a 9 - a-b 'a b' ' a' 'a ' a. .a 'a;b' 'x;rm -rf ~' '$x' '$(cmd)' '`cmd`' \
              'a[1]' 'a]' '*' '?' '@' 'a=b' "it's" 'é' "a
b"; do
        assert_rc 1 'shlibs.isvarname "$_n"' "[$_n]"
    done
}

test_several_names() {
    assert_ok 'shlibs.isvarname a _b c1'
    assert_rc 1 "shlibs.isvarname a 'b c' d" "one bad name among good ones"
    assert_rc 1 "shlibs.isvarname a b ''" "an empty last name"
    assert_rc 1 "shlibs.isvarname '1x' a"
    assert_rc 1 'shlibs.isvarname' "no name at all"
}

test_never_runs_its_argument() {
    shlibs.isvarname '$(touch ran)'
    shlibs.isvarname '`touch ran2`'
    shlibs.isvarname ok '$(touch ran3)'
    assert_no_file ran
    assert_no_file ran2
    assert_no_file ran3
}

test_prints_nothing() {
    run "shlibs.isvarname 'a-b'"
    assert_empty "$OUT$ERR"
}

# ---- performance ------------------------------------------------------------

# One case statement and a function call: about 2-4 us more than the check written inline.
test_perf() {
    assert_perf 50 200 'shlibs.isvarname my_var' 'one name'
    assert_perf 100 200 'shlibs.isvarname my_var other_var third_var x5' 'four names'
}
