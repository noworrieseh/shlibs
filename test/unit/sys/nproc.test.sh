# import: sys.nproc

test_is_a_positive_number() {
    run 'sys.nproc'
    assert_match "$OUTL" '^[0-9]+$'
    [ "$OUTL" -ge 1 ] || fail "expected at least 1 cpu, got $OUTL"
}

test_matches_the_system() {
    assert_out "$(getconf _NPROCESSORS_ONLN)" 'sys.nproc'
}

# ---- performance ------------------------------------------------------------

# Runs getconf(1).
test_perf() {
    assert_perf 2500 10 'sys.nproc'
}
