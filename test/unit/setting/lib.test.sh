# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: setting

test_lists_in_declaration_order() {
    setting.define l1.a 1 'first'
    setting.define l1.b 2
    run 'setting.lib l1'
    assert_eq 0 "$RC"
    assert_eq "l1.a=1  # first [default: 1]
l1.b=2  # [default: 2]
" "$OUT"
}

test_shows_the_current_value() {
    setting.define l2.a 1 'doc'
    setting.set l2.a 9
    run 'setting.lib l2'
    assert_eq "l2.a=9  # doc [default: 1]
" "$OUT"
}

test_a_library_includes_its_sub_libraries_only() {
    setting.define l3.x.y 1 'deep'
    setting.define l3z.k 2 'other library'
    run 'setting.lib l3'
    assert_eq "l3.x.y=1  # deep [default: 1]
" "$OUT" "l3z is not l3"
}

test_no_argument_lists_everything() {
    setting.define l4.a 1
    run 'setting.lib'
    assert_eq 0 "$RC"
    assert_contains "$OUT" 'l4.a=1'
}

test_nothing_to_list() {
    assert_rc 1 'setting.lib nosuch'
    run 'setting.lib nosuch'; assert_eq '' "$OUT"
}

test_bad_arguments() {
    assert_rc 2 'setting.lib a b'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    setting.define tp.l v 'perf'
    assert_perf 300 1000 'setting.lib tp >/dev/null' 'setting.lib'
}
