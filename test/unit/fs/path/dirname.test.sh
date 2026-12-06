# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path

same_as_dirname() { run "dirname $1"; _e=$OUTL; run "fs.path.dirname $1"; assert_eq "$_e" "$OUTL" "dirname $1"; }

test_matches_system_dirname() {
    for p in /a/b/c /a/b/ a / a/b /a "a//b//" "'x y/z w'" //a a//b; do
        same_as_dirname "$p"
    done
}

test_empty_path_fails() {
    assert_rc 1 "fs.path.dirname ''"
}

test_output_variable_last_argument() {
    fs.path.dirname /a/b/c d
    assert_eq /a/b "$d"
}

test_output_variable_with_v() {
    fs.path.dirname -v d /a/b/c
    assert_eq /a/b "$d"
}

test_bad_arguments() {
    assert_rc 2 "fs.path.dirname a 'bad name'"
    assert_rc 2 "fs.path.dirname -v a b c"
    assert_rc 2 "fs.path.dirname -q a"
}

test_no_globals_left() {
    fs.path.dirname /a/b r
    assert_eq "" "${__dn_v-}${__dn_p-}${__rc-}"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'fs.path.dirname /a/b/c.txt v'
}
