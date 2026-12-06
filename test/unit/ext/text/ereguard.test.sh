# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.text.ereguard

test_plain_expressions_are_in_the_subset() {
    for _re in 'abc' 'a+b*c?' '^a.*z$' '([a-z]+)-([0-9]+)' '[0-9]{2,3}' 'a{2}' '[[:alpha:]]' '\.' '\(x\)' '\\' 'a\-b' '[^]a]'; do
        ext.text.ereguard "$_re" || fail "should be in the subset: $_re"
    done
}

test_expressions_the_engines_read_differently_are_out() {
    for _re in 'a|b' '(a|b)' '(ab)*' '(ab)+' '(ab)?' '(ab){2}' 'a*?' 'a+?' 'a??' 'a{2}?' 'a*+' 'a++' '(?i)a' '()' \
               '\d' '\w' '\s' '\b' '\1' '\<' '\>' '\' '[\]' 'a\[' '[.a.]' '[=a=]' 'a{' 'a{x}' 'a{,3}' 'a{1,2,3}' 'a{3'; do
        if ext.text.ereguard "$_re"; then fail "should be out of the subset: $_re"; fi
    done
}

test_empty_and_missing_arguments_are_out() {
    ext.text.ereguard ''; _a=$?
    ext.text.ereguard; _b=$?
    assert_eq 1 "$_a"; assert_eq 1 "$_b"
}

test_perf() {
    assert_perf 3000 30 'ext.text.ereguard "([a-z]+)-([0-9]{2})"'
}
