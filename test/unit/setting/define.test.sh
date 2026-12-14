# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: setting

# One setting per test (each test declares its own KEY): a declared setting stays declared.

test_declare_sets_the_default() {
    setting.define d1.color blue 'a color'
    assert_eq 0 "$?"
    assert_eq blue "$SHLIBS_CFG_d1_color" "the variable"
    setting.get d1.color v; assert_eq blue "$v" "setting.get"
}

test_declare_keeps_a_value_set_before() {
    SHLIBS_CFG_d2_color=red
    setting.define d2.color blue
    setting.get d2.color v; assert_eq red "$v" "set before the declaration"
    setting.reset d2.color
    setting.get d2.color v; assert_eq blue "$v" "reset gives the default"
}

test_declare_keeps_an_empty_value_set_before() {
    SHLIBS_CFG_d3_color=
    setting.define d3.color blue
    setting.get d3.color v; assert_eq '' "$v" "set but empty counts as set"
}

test_declare_again_changes_nothing() {
    setting.define d4.n 1
    setting.set d4.n 5
    setting.define d4.n 2
    assert_eq 0 "$?"
    setting.get d4.n v; assert_eq 5 "$v" "value kept"
    setting.reset d4.n
    setting.get d4.n v; assert_eq 1 "$v" "first default kept"
}

test_default_is_stored_as_it_is() {
    setting.define d5.mode 'a  b $HOME $(echo x)'
    setting.get d5.mode v; assert_eq 'a  b $HOME $(echo x)' "$v" "never evaluated"
}

test_bad_arguments() {
    assert_rc 2 'setting.define nodot 1'
    assert_rc 2 'setting.define .a 1'
    assert_rc 2 'setting.define a. 1'
    assert_rc 2 'setting.define a..b 1'
    assert_rc 2 'setting.define "a b.c" 1'
    assert_rc 2 'setting.define "a.b;x" 1'
    assert_rc 2 'setting.define ""  1'
    assert_rc 2 'setting.define a.b'
    assert_rc 2 'setting.define a.b 1 doc extra'
    assert_rc 2 'setting.define'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    setting.define tp.d v
    assert_perf 100 1000 'setting.define tp.d v' 'setting.define (declared again)'
}
