# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.bundled

# Outside a bundle nothing is bundled (lib/shlibs/_bundle has the other side, tested through
# test/unit/shlibs/export.test.sh).
test_nothing_is_bundled_outside_a_bundle() {
    v=stale
    assert_rc 1 'shlibs.bundled "$SHLIBS_LIB/cmd/curl" v'
    shlibs.bundled "$SHLIBS_LIB/cmd/curl" v
    assert_empty "$v"
    run 'shlibs.bundled "$SHLIBS_LIB/cmd/curl"'
    assert_eq 1 "$RC"
    assert_empty "$OUT"
}

test_bad_output_variable_name() { assert_rc 2 "shlibs.bundled x 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 100 500 'shlibs.bundled "$SHLIBS_LIB/cmd/curl" v'; }
