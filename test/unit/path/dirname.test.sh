# import: path

same_as_dirname() { run "dirname $1"; _e=$OUTL; run "path.dirname $1"; assert_eq "$_e" "$OUTL" "dirname $1"; }

test_matches_system_dirname() {
    for p in /a/b/c /a/b/ a / a/b /a "a//b//" "'x y/z w'" //a a//b; do
        same_as_dirname "$p"
    done
}

test_empty_path_fails() {
    assert_rc 1 "path.dirname ''"
}

test_output_variable_last_argument() {
    path.dirname /a/b/c d
    assert_eq /a/b "$d"
}

test_output_variable_with_v() {
    path.dirname -v d /a/b/c
    assert_eq /a/b "$d"
}

test_bad_arguments() {
    assert_rc 2 "path.dirname a 'bad name'"
    assert_rc 2 "path.dirname -v a b c"
    assert_rc 2 "path.dirname -q a"
}

test_no_globals_left() {
    path.dirname /a/b r
    assert_eq "" "${__dn_v-}${__dn_p-}${__rc-}"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'path.dirname /a/b/c.txt v'
}
