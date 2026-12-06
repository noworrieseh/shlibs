# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.upper

test_registers_a_new_name() {
    xfail_on "all" "shlibs/__init__ imports register before hasmodule, so the hasmodule alias does not exist when register is defined"
    assert_ok 'shlibs.register shout str.upper'
    assert_ok 'shlibs.hasmodule shout'
}

test_existing_name_is_refused() {
    xfail_on "all" "shlibs/__init__ imports register before hasmodule, so the hasmodule alias does not exist when register is defined"
    assert_rc 1 'shlibs.register str.upper str.upper'
}

test_unknown_target_is_refused() {
    assert_rc 2 'shlibs.register newname no.such.module'
    assert_rc 1 'shlibs.hasmodule newname'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 10000 200 'shlibs.register shout str.upper'   # 1 to 2.5 ms on macOS
}
