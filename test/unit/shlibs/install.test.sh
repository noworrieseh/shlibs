# import: shlibs.install

setup() {
    mkdir -p src/mylib
    echo 'echo hello' > src/mylib/__init__
    SHLIBS_LIB="$TEST_DIR/lib"
    SHLIBS_SOURCES="$TEST_DIR/src"
}

test_copies_a_library_from_a_source() {
    run 'shlibs.install mylib'
    assert_eq 0 "$RC"
    assert_file "$TEST_DIR/lib/mylib/__init__"
}

test_already_installed_is_fine() {
    shlibs.install mylib
    assert_ok 'shlibs.install mylib'
}

test_library_that_does_not_exist() {
    assert_rc 1 'shlibs.install nosuchlib'
}

test_dotted_names_map_to_directories() {
    xfail_on "all" "install copies outer/inner to lib/inner instead of lib/outer/inner"
    mkdir -p src/outer/inner; echo x > src/outer/inner/__init__
    shlibs.install outer.inner
    assert_file "$TEST_DIR/lib/outer/inner/__init__"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    shlibs.install mylib
    assert_perf 100 10 'shlibs.install mylib' 'already installed'
}
