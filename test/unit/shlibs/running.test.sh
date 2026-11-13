# import: shlibs.running

test_names_the_calling_script() {
    run 'shlibs.running'
    assert_nonempty "$OUTL"
}
