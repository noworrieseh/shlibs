# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.pathlist
# import: data.array
# import: data.map

setup() { data.array.global A; }

test_splits_on_colon() {
    export SHLIBS_TEST_PATHS='/bin:/usr/bin:/usr/local/bin'
    fs.pathlist.array SHLIBS_TEST_PATHS A
    data.array.length A n
    assert_eq 3 "$n"
    data.array.get A 0 v; assert_eq /bin "$v"
    data.array.get A 1 v; assert_eq /usr/bin "$v"
    data.array.get A 2 v; assert_eq /usr/local/bin "$v"
}

test_keeps_empty_entries() {
    export SHLIBS_TEST_PATHS=':a::b:'
    fs.pathlist.array SHLIBS_TEST_PATHS A
    data.array.length A n
    assert_eq 5 "$n"
    data.array.get A 0 v; assert_eq '' "$v"
    data.array.get A 1 v; assert_eq a "$v"
    data.array.get A 2 v; assert_eq '' "$v"
    data.array.get A 3 v; assert_eq b "$v"
    data.array.get A 4 v; assert_eq '' "$v"
}

test_empty_value_is_one_empty_entry() {
    export SHLIBS_TEST_PATHS=
    fs.pathlist.array SHLIBS_TEST_PATHS A
    data.array.length A n
    assert_eq 1 "$n"
    data.array.get A 0 v
    assert_eq '' "$v"
}

test_unset_name_gives_no_entries() {
    data.array.append A stale
    unset SHLIBS_TEST_PATHS
    fs.pathlist.array SHLIBS_TEST_PATHS A
    assert_eq 1 $?
    data.array.length A n
    assert_eq 0 "$n"
}

test_array_is_replaced() {
    data.array.append A stale
    export SHLIBS_TEST_PATHS='/new'
    fs.pathlist.array SHLIBS_TEST_PATHS A
    data.array.length A n
    assert_eq 1 "$n"
    data.array.get A 0 v
    assert_eq /new "$v"
}

test_variable_is_unchanged() {
    export SHLIBS_TEST_PATHS=' /a b :/c '
    fs.pathlist.array SHLIBS_TEST_PATHS A
    assert_eq ' /a b :/c ' "$SHLIBS_TEST_PATHS"
    data.array.get A 0 v
    assert_eq ' /a b ' "$v"
    data.array.get A 1 v
    assert_eq '/c ' "$v"
}

test_prints_nothing() {
    export SHLIBS_TEST_PATHS='/bin'
    assert_eq '' "$(fs.pathlist.array SHLIBS_TEST_PATHS A)"
}

test_bad_arguments() {
    export SHLIBS_TEST_PATHS='/bin'
    assert_rc 2 'fs.pathlist.array SHLIBS_TEST_PATHS'
    assert_rc 2 'fs.pathlist.array SHLIBS_TEST_PATHS A extra'
    assert_rc 2 "fs.pathlist.array 'bad name' A"
    assert_rc 2 "fs.pathlist.array SHLIBS_TEST_PATHS 'bad name'"
    S=scalar
    assert_rc 2 'fs.pathlist.array SHLIBS_TEST_PATHS S'
    data.map.global M
    assert_rc 2 'fs.pathlist.array SHLIBS_TEST_PATHS M'
}

test_unset_name_with_bad_out_is_2() {
    unset SHLIBS_TEST_PATHS
    assert_rc 2 "fs.pathlist.array SHLIBS_TEST_PATHS 'bad name'"
    assert_rc 2 "fs.pathlist.array 'bad name' A"
}

test_leaves_no_variables() {
    export SHLIBS_TEST_PATHS='/bin'
    fs.pathlist.array SHLIBS_TEST_PATHS A
    assert_no_vars __fs_pathlist_array_
}

# ---- performance ------------------------------------------------------------

test_perf() {
    SHLIBS_TEST_PATHS='/bin:/usr/bin:/usr/local/bin'
    case $TEST_SHELL in
        bash3) _b=2500 ;;
        *)     _b=1000 ;;
    esac
    assert_perf "$_b" 200 'fs.pathlist.array SHLIBS_TEST_PATHS A'
}
