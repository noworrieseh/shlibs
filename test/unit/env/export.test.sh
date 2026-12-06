# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.export

test_export_with_value() {
    unset XV
    env.export XV 'v 1'
    assert_eq 'v 1' "$(sh -c 'printf %s "$XV"')"
}

test_export_existing() {
    XE=old
    env.export XE
    assert_eq old "$(sh -c 'printf %s "$XE"')"
}

test_from_a_function_is_global() {
    f() { env.export XF inner; }
    unset XF
    f
    assert_eq inner "$(sh -c 'printf %s "$XF"')"
}

test_bad_arguments() {
    assert_rc 2 "env.export"
    assert_rc 2 "env.export 'bad name' x"
    assert_rc 2 "env.export UID 1"
    assert_rc 2 "env.export A b c"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'env.export XP value'
}
