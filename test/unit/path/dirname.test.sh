# import: path

same_as_dirname() { run "dirname $1"; _e=$OUTL; run "path.dirname $1"; assert_eq "$_e" "$OUTL" "dirname $1"; }

test_matches_system_dirname() {
    for p in /a/b/c /a/b/ a / a/b /a "a//b//" "'x y/z w'"; do
        same_as_dirname "$p"
    done
}

test_empty_path_fails() {
    assert_rc 1 "path.dirname ''"
}

test_output_variable() {
    path.dirname -v d /a/b/c
    assert_eq /a/b "$d"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 200 'path.dirname /a/b/c.txt v'
}
