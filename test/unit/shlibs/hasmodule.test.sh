# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: str.upper

test_imported_module_exists() { assert_ok 'shlibs.hasmodule str.upper'; }
test_unknown_module_does_not() { assert_rc 1 'shlibs.hasmodule no.such.module'; }

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'shlibs.hasmodule str.upper'
}
