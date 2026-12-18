# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: sys.distro

test_names_a_distro() {
    run 'sys.distro'
    assert_eq 0 "$RC"
    assert_nonempty "$OUTL"
}

test_into_variable() {
    sys.distro _v
    assert_eq 0 "$?"
    assert_eq "$(sys.distro)" "$_v"
}

test_bad_variable_name() {
    assert_rc 2 'sys.distro 1bad'
    assert_rc 2 'sys.distro "a-b"'
}

# ---- performance ------------------------------------------------------------

# Reads sys.arch.info distro (a cached data.map.get).
test_perf() {
    sys.distro _v
    case $TEST_SHELL in
        bash3|dash) _budget=300 ;;   # emulated data.map.get (lib/data/map)
        *)        _budget=250 ;;
    esac
    assert_perf "$_budget" 50 'sys.distro _v'
}
