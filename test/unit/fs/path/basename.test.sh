# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path

same_as_basename() { run "basename $1"; _e=$OUTL; run "fs.path.basename $1"; assert_eq "$_e" "$OUTL" "basename $1"; }

test_matches_system_basename() {
    for p in /a/b/c.txt /a/b/ a / // a//b// "'x y/z w'" /a/b/c.txt.bak; do
        same_as_basename "$p"
    done
}

test_suffix_removed() {
    run "basename /a/c.txt .txt"; _e=$OUTL
    assert_out "$_e" "fs.path.basename -s .txt /a/c.txt"
}

test_suffix_equal_to_name_is_kept() {
    run "basename .txt .txt"; _e=$OUTL
    assert_out "$_e" "fs.path.basename -s .txt .txt"
}

test_suffix_is_not_a_pattern() {
    fs.path.basename -s '.*' foo.txt r;  assert_eq foo.txt "$r" "-s '.*'"
    fs.path.basename -s '*' foo.txt r;   assert_eq foo.txt "$r" "-s '*'"
}

test_output_variable_last_argument() {
    fs.path.basename /a/b/c v
    assert_eq c "$v"
    fs.path.basename -s .txt /a/b/c.txt v
    assert_eq c "$v"
}

test_output_variable_with_v() {
    fs.path.basename -v v /a/b/c
    assert_eq c "$v"
}

test_dash_dash_ends_options() {
    fs.path.basename -- -x/-y v
    assert_eq "-y" "$v"
}

test_bad_arguments() {
    assert_rc 1 "fs.path.basename ''"
    assert_rc 2 "fs.path.basename -v 'bad name' abc"
    assert_rc 2 "fs.path.basename abc 'bad name'"
    assert_rc 2 "fs.path.basename -v a abc b"
    assert_rc 2 "fs.path.basename -x abc"
    assert_rc 2 "fs.path.basename -s"
}

test_no_globals_left() {
    fs.path.basename -s .c /a/b.c r
    assert_eq "" "${__bn_s-}${__bn_v-}${__bn_p-}${__rc-}"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'fs.path.basename /a/b/c.txt v'
}
