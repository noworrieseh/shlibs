# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: setting

test_reset_gives_the_default() {
    setting.define r1.k fast
    setting.set r1.k slow
    setting.reset r1.k
    assert_eq 0 "$?"
    setting.get r1.k v; assert_eq fast "$v"
}

test_reset_an_unchanged_setting() {
    setting.define r2.k fast
    setting.reset r2.k
    assert_eq 0 "$?"
    setting.get r2.k v; assert_eq fast "$v"
}

test_reset_a_value_set_before_the_declaration() {
    SHLIBS_CFG_r3_k=env
    setting.define r3.k fast
    setting.reset r3.k
    setting.get r3.k v; assert_eq fast "$v" "the default, not the value that was kept"
}

test_reset_an_empty_default() {
    setting.define r4.k ''
    setting.set r4.k x
    setting.reset r4.k
    setting.get r4.k v; assert_eq '' "$v"
}

test_unknown_key() {
    assert_rc 1 'setting.reset nosuch.key'
}

test_bad_arguments() {
    assert_rc 2 'setting.reset'
    assert_rc 2 'setting.reset a.b c'
    assert_rc 2 'setting.reset nodot'
    assert_rc 2 'setting.reset "a b.c"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    setting.define tp.r v
    assert_perf 100 1000 'setting.reset tp.r' 'setting.reset'
}
