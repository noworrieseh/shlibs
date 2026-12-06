# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.install

setup() {
    mkdir -p src/mylib
    echo 'echo hello' > src/mylib/__init__
    SHLIBS_LIB="$TEST_DIR/lib"
    SHLIBS_SOURCES="$TEST_DIR/src"
}

# a directory in SHLIBS_SOURCES is read in place (see lib/shlibs/exists), so there is nothing to install
test_a_library_in_a_directory_source_is_found_and_not_copied() {
    run 'shlibs.install mylib'
    assert_eq 0 "$RC"
    assert_no_file "$TEST_DIR/lib/mylib"
}

test_already_installed_is_fine() {
    shlibs.install mylib
    assert_ok 'shlibs.install mylib'
}

test_library_that_does_not_exist() {
    assert_rc 1 'shlibs.install nosuchlib'
}

# the case install used to get wrong by copying outer/inner to lib/inner: nothing is copied now
test_dotted_names_map_to_directories() {
    mkdir -p src/outer/inner; echo x > src/outer/inner/__init__
    shlibs.install outer.inner
    assert_eq 0 "$?"
    assert_no_file "$TEST_DIR/lib/inner"
    assert_no_file "$TEST_DIR/lib/outer"
    shlibs.exists outer.inner k
    assert_eq "0 package" "$? $k"
}

# only an http entry is ever fetched into the library: a directory entry is never copied
test_a_library_found_nowhere_is_status_1_and_nothing_is_copied() {
    assert_rc 1 'shlibs.install nowhere.at.all'
    assert_no_file "$TEST_DIR/lib/nowhere"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # installed: in the library root, which is searched first
    mkdir -p lib
    cp -a src/mylib lib/
    assert_perf 100 10 'shlibs.install mylib' 'already installed'
}
