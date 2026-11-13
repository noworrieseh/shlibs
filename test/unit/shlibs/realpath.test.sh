# import: shlibs.pwd shlibs.realpath

test_directory() {
    mkdir d
    assert_out "$(cd d && pwd -P)" 'shlibs.realpath d'
}

test_file_in_an_existing_directory() {
    mkdir d; : > d/f.txt
    assert_out "$(cd d && pwd -P)/f.txt" 'shlibs.realpath d/f.txt'
}

test_symlinked_directory_is_resolved() {
    mkdir real; ln -s real link
    assert_out "$(cd real && pwd -P)" 'shlibs.realpath link'
}

test_missing_directory_is_reported() {
    xfail_on "bash bash3 sh" "realpath calls print, which only exists in zsh"
    run 'shlibs.realpath nosuchdir/x'
    assert_contains "$OUT" "does not exist"
}

# ---- performance ------------------------------------------------------------

# Runs in a subshell.
test_perf() {
    mkdir d
    assert_perf 2500 20 'shlibs.realpath d'
}
