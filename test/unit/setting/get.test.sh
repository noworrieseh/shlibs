# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: setting

test_get_into_a_variable_and_printed() {
    setting.define g1.color blue
    setting.get g1.color v; assert_eq blue "$v" "OUTVAR"
    run 'setting.get g1.color'; assert_eq "blue
" "$OUT" "printed"
}

test_get_an_empty_value() {
    setting.define g2.k ''
    v=x; setting.get g2.k v; assert_eq 0 "$?"; assert_eq '' "$v" "empty is a value"
}

_g3_scoped() {
    local SHLIBS_CFG_g3_x=inner
    setting.get g3.x _g3_in
}

test_get_sees_a_local() {
    setting.define g3.x outer
    _g3_scoped
    assert_eq inner "$_g3_in" "seen inside"
    setting.get g3.x v; assert_eq outer "$v" "outside"
}

test_unknown_key() {
    assert_rc 1 'setting.get nosuch.key'
    v=x; setting.get nosuch.key v; assert_eq '' "$v" "OUTVAR emptied"
}

test_bad_arguments() {
    assert_rc 2 'setting.get'
    assert_rc 2 'setting.get nodot'
    assert_rc 2 'setting.get a..b'
    assert_rc 2 'setting.get a.b c d'
    setting.define g4.k v
    assert_rc 2 'setting.get g4.k "bad name"'
    assert_rc 2 'setting.get g4.k 1x'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    setting.define tp.g v
    assert_perf 100 1000 'setting.get tp.g _v' 'setting.get'
}
