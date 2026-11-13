# import: shlibs.running

test_names_the_calling_script() {
    run 'shlibs.running'
    assert_nonempty "$OUTL"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'shlibs.running'
}
