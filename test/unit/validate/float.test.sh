# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: validate

test_values() {
    for s in 1 -1.5 .5 1. 1e3 -2.5E-2 +0; do
        assert_ok "validate.float '$s'" "[$s]"
    done
}

test_inf_nan() {
    for s in inf Inf INF -inf +inf infinity Infinity -INFINITY nan NaN NAN -nan +nan; do
        assert_ok "validate.float '$s'" "[$s]"
    done
}

test_rejects() {
    for s in . 1e 1.2.3 --1 1e2e3 ''; do
        assert_fails "validate.float '$s'" "[$s]"
    done
}

test_rejects_inf_nan_forms() {
    # a sign alone, a doubled sign, extra letters, a split word, a number joined to a word
    for s in - + --inf -+inf infin infinit infinityx infx nann nan1 in f 1inf inf1 inf.0 'nan(1)'; do
        assert_fails "validate.float '$s'" "[$s]"
    done
}

test_rejects_python_extras() {
    # what Python float() takes on top of the text form: underscores, white space, hex floats
    for s in 1_000 1_0.5 ' 1' '1 ' ' inf' 'nan ' 0x1p3 0x10; do
        assert_fails "validate.float '$s'" "[$s]"
    done
}

test_number_still_rejects() {
    # validate.number is unchanged by validate.float
    for s in inf -inf nan infinity; do
        assert_fails "validate.number '$s'" "[$s]"
    done
}

test_args() {
    assert_rc 2 'validate.float'
    assert_rc 2 'validate.float 1 2'
}

test_perf() { assert_perf 250 500 'validate.float -2.5E-2'; }
