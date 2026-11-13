# import: shlibs.cmdline

# Runs the real command line tool (its own shebang shell) rather than the shell under test.
test_list_shows_the_libraries() {
    run '"$TEST_ROOT/shlibs" list'
    assert_contains "$OUT" "Library: array"
    assert_contains "$OUT" "Library: path"
}
