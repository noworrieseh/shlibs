# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.aliases

# A fixture library t in TEST_DIR (SHLIBS_LIB points there inside each test's subshell): a table
# with a plain row, a placeholder row, a sub-library row and a row that needs a module.
__tal_echo() { printf '%s' "$*"; }
__tal_dep() { :; }

setup() {
    mkdir -p "$TEST_DIR/t"
    cat > "$TEST_DIR/t/__aliases__" <<'EOF'
# fixture
K = a b

t.one        -      __tal_echo one
t.{K}.two    -      __tal_echo two {K}
t.sub.three  -      __tal_echo three
t.needy      t.dep  __tal_echo needy
EOF
    printf '%s\n' 'SHLIBS_ALIAS=__tal_dep' > "$TEST_DIR/t/dep"
    __tal_lib=$SHLIBS_LIB
    SHLIBS_LIB=$TEST_DIR
}

teardown() { SHLIBS_LIB=$__tal_lib; }

# has NAME...: status 0 when every NAME is an alias
has() { for __n in "$@"; do alias "$__n" >/dev/null 2>&1 || return 1; done; }

test_import_exact_row_makes_only_that_name() {
    assert_ok 'shlibs.import t.one'
    assert_ok 'has t.one'
    assert_rc 1 'has t.a.two'
    assert_rc 1 'has t.sub.three'
    run 't.one x'
    assert_eq 'one x' "$OUT"
}

test_import_placeholder_row_fills_the_value() {
    assert_ok 'shlibs.import t.b.two'
    assert_ok 'has t.b.two'
    assert_rc 1 'has t.a.two'
    run 't.b.two x'
    assert_eq 'two b x' "$OUT"
}

test_import_prefix_makes_the_names_under_it() {
    assert_ok 'shlibs.import t.a'
    assert_ok 'has t.a.two'
    assert_rc 1 'has t.b.two'
    assert_rc 1 'has t.one'
}

test_import_imports_needs_first() {
    assert_rc 1 'has t.dep'
    assert_ok 'shlibs.import t.needy'
    assert_ok 'has t.needy t.dep'
}

test_aliases_all() {
    assert_ok 'shlibs.aliases t'
    assert_ok 'has t.one t.a.two t.b.two t.sub.three t.needy t.dep'
}

test_aliases_prefix() {
    assert_ok 'shlibs.aliases t t.sub'
    assert_ok 'has t.sub.three'
    assert_rc 1 'has t.one'
    assert_rc 1 'has t.a.two'
}

test_existing_alias_is_kept() {
    alias t.one='__tal_echo mine'
    assert_ok 'shlibs.aliases t'
    run 't.one'
    assert_eq 'mine' "$OUT"
}

test_unknown_names() {
    assert_rc 1 'shlibs.aliases t t.nope'
    assert_rc 1 'shlibs.aliases nosuch'
    assert_rc 1 '__shlibs_aliases_import t.nope'
    # an unknown name is logged and skipped, as for any library (lib/shlibs/import)
    shlibs.import t.nope 2>/dev/null
    assert_rc 1 'has t.nope'
}

test_bad_arguments() {
    assert_rc 2 'shlibs.aliases'
    assert_rc 2 'shlibs.aliases t t.one extra'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 5000 50 'unalias t.b.two 2>/dev/null; shlibs.import t.b.two' 'import one table name'
    assert_perf 5000 50 'shlibs.aliases t' 'shlibs.aliases, every name existing'
}
