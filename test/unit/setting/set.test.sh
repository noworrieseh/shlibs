# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: setting

test_set_stores_the_value_as_it_is() {
    setting.define s1.mode fast
    setting.set s1.mode 'a  b $HOME $(echo x)'
    assert_eq 0 "$?"
    setting.get s1.mode v; assert_eq 'a  b $HOME $(echo x)' "$v" "never evaluated"
    assert_eq 'a  b $HOME $(echo x)' "$SHLIBS_CFG_s1_mode" "the variable"
}

test_set_an_empty_value() {
    setting.define s2.mode fast
    setting.set s2.mode ''
    setting.get s2.mode v; assert_eq '' "$v" "empty is a value"
}

_s3_scoped() {
    local SHLIBS_CFG_s3_x=inner
    setting.set s3.x changed
    setting.get s3.x _s3_in
}

test_set_changes_the_callers_local() {
    setting.define s3.x outer
    _s3_scoped
    assert_eq changed "$_s3_in" "the local was changed"
    setting.get s3.x v; assert_eq outer "$v" "untouched outside"
}

test_unknown_key() {
    assert_rc 1 'setting.set nosuch.key 1'
}

test_bad_arguments() {
    assert_rc 2 'setting.set'
    assert_rc 2 'setting.set a.b'
    assert_rc 2 'setting.set a.b c d'
    assert_rc 2 'setting.set nodot 1'
    assert_rc 2 'setting.set "a b.c" 1'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    setting.define tp.s v
    assert_perf 100 1000 'setting.set tp.s w' 'setting.set'
}
