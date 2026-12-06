# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.which

test_finds_a_command() {
    run 'shlibs.which sh'
    assert_eq 0 "$RC"
    assert_eq "$(command -v sh)" "$OUTL"
}

test_unknown_command_fails() {
    assert_fails 'shlibs.which no-such-command-xyz'
}

# ---- performance ------------------------------------------------------------

# Runs which(1).
test_perf() {
    assert_perf 5000 10 'shlibs.which sh'
}
