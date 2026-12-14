# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs
# import: shlibs.setting
# import: shlibs.settings
# import: shlibs.get
# import: shlibs.set
# import: shlibs.reset

# One setting per test (each test declares its own KEY): a declared setting stays declared.

test_declare_sets_the_default() {
    shlibs.setting t1.color blue 'a color'
    assert_eq 0 "$?"
    assert_eq blue "$SHLIBS_CFG_t1_color" "the variable"
    shlibs.get t1.color v; assert_eq blue "$v" "shlibs.get"
    run 'shlibs.get t1.color'; assert_eq "blue
" "$OUT" "printed"
}

test_declare_keeps_a_value_set_before() {
    SHLIBS_CFG_t2_color=red
    shlibs.setting t2.color blue
    shlibs.get t2.color v; assert_eq red "$v" "set before the declaration"
    shlibs.reset t2.color
    shlibs.get t2.color v; assert_eq blue "$v" "reset gives the default"
}

test_declare_again_changes_nothing() {
    shlibs.setting t3.n 1
    shlibs.set t3.n 5
    shlibs.setting t3.n 2
    assert_eq 0 "$?"
    shlibs.get t3.n v; assert_eq 5 "$v" "value kept"
    shlibs.reset t3.n
    shlibs.get t3.n v; assert_eq 1 "$v" "first default kept"
}

test_set_and_reset() {
    shlibs.setting t4.mode fast
    shlibs.set t4.mode 'a  b $HOME $(echo x)'
    assert_eq 0 "$?"
    shlibs.get t4.mode v; assert_eq 'a  b $HOME $(echo x)' "$v" "stored as it is"
    shlibs.set t4.mode ''
    shlibs.get t4.mode v; assert_eq '' "$v" "empty is a value"
    shlibs.reset t4.mode
    shlibs.get t4.mode v; assert_eq fast "$v"
}

_t5_scoped() {
    local SHLIBS_CFG_t5_x=inner
    shlibs.get t5.x _t5_in
    shlibs.set t5.x changed
}

test_local_scopes_a_change() {
    shlibs.setting t5.x outer
    _t5_scoped
    assert_eq inner "$_t5_in" "seen inside"
    shlibs.get t5.x v; assert_eq outer "$v" "untouched outside"
}

test_unknown_key() {
    assert_rc 1 'shlibs.get nosuch.key'
    v=x; shlibs.get nosuch.key v; assert_eq '' "$v" "OUTVAR emptied"
    assert_rc 1 'shlibs.set nosuch.key 1'
    assert_rc 1 'shlibs.reset nosuch.key'
}

test_bad_arguments() {
    assert_rc 2 'shlibs.setting nodot 1'
    assert_rc 2 'shlibs.setting .a 1'
    assert_rc 2 'shlibs.setting a. 1'
    assert_rc 2 'shlibs.setting a..b 1'
    assert_rc 2 'shlibs.setting "a b.c" 1'
    assert_rc 2 'shlibs.setting "a.b;x" 1'
    assert_rc 2 'shlibs.setting a.b'
    assert_rc 2 'shlibs.set a.b'
    assert_rc 2 'shlibs.get'
    shlibs.setting t6.k v
    assert_rc 2 'shlibs.get t6.k "bad name"'
    assert_rc 2 'shlibs.reset'
    assert_rc 2 'shlibs.settings a b'
}

test_settings_lists_by_library() {
    shlibs.setting t7.a 1 'first'
    shlibs.setting t7.b 2
    shlibs.setting t7x.c 3
    shlibs.set t7.a 9
    run 'shlibs.settings t7'
    assert_eq "t7.a=9  # first [default: 1]
t7.b=2  # [default: 2]
" "$OUT"
    assert_rc 1 'shlibs.settings nosuchlib'
    run 'shlibs.settings'
    assert_contains "$OUT" 't7x.c=3'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    shlibs.setting tp.k v
    assert_perf 100 1000 'shlibs.get tp.k _v' 'shlibs.get'
    assert_perf 100 1000 'shlibs.set tp.k w' 'shlibs.set'
}
