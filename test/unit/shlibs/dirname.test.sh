# import: shlibs.dirname

test_matches_system_dirname() {
    for p in /a/b/c /a/b /a; do
        run "dirname $p"; _e=$OUTL
        assert_out "$_e" "shlibs.dirname $p" "dirname $p"
    done
}

test_relative_path_has_no_dot_prefix() {
    xfail_on "all" "dirname adds a ./ prefix to relative paths (a/b gives ./a, real dirname gives a)"
    run "dirname a/b"; _e=$OUTL
    assert_out "$_e" "shlibs.dirname a/b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 500 'shlibs.dirname /a/b/c.txt'
}
