# import: path

same_as_basename() { run "basename $1"; _e=$OUTL; run "path.basename $1"; assert_eq "$_e" "$OUTL" "basename $1"; }

test_matches_system_basename() {
    for p in /a/b/c.txt /a/b/ a / // a//b// "'x y/z w'" /a/b/c.txt.bak; do
        same_as_basename "$p"
    done
}

test_suffix_removed() {
    run "basename /a/c.txt .txt"; _e=$OUTL
    assert_out "$_e" "path.basename -s .txt /a/c.txt"
}

test_suffix_equal_to_name_is_kept() {
    run "basename .txt .txt"; _e=$OUTL
    assert_out "$_e" "path.basename -s .txt .txt"
}

test_output_variable() {
    path.basename -v v /a/b/c
    assert_eq c "$v"
}

test_invalid_variable_name_rejected() {
    assert_rc 2 "path.basename -v 'bad name' abc"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 200 'path.basename -v v /a/b/c.txt'
}
