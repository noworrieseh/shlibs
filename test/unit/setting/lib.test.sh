# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: setting

test_lists_by_library() {
    setting.define l1.a 1 'first'
    setting.define l1.b 2
    setting.define l1x.c 3
    setting.set l1.a 9
    run 'setting.lib l1'
    assert_eq "l1.a=9  # first [default: 1]
l1.b=2  # [default: 2]
" "$OUT" "declaration order, current value, description and default"
    assert_rc 1 'setting.lib nosuchlib'
    run 'setting.lib'
    assert_contains "$OUT" 'l1x.c=3'
}

test_lists_sub_libraries() {
    setting.define l2.net.http.a 1
    setting.define l2.net.tcp.b 2
    setting.define l2.nets.c 3
    run 'setting.lib l2.net'
    assert_eq "l2.net.http.a=1  # [default: 1]
l2.net.tcp.b=2  # [default: 2]
" "$OUT" "sub-libraries included, l2.nets not"
}

test_bad_arguments() {
    assert_rc 2 'setting.lib a b'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    setting.define tp.l v
    assert_perf 100 1000 'setting.lib tp >/dev/null' 'setting.lib'
}
