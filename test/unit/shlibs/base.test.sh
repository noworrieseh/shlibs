# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.base

# A throwaway library under $TEST_DIR/lib, found through SHLIBS_LIB, so that the modules go through the
# real shlibs.import.  Variant files are named for the shell under test (SHLIBS_SHELL_INT).
__sbt_lib() {
    __sbt_d=$TEST_DIR/lib/sbt
    mkdir -p "$__sbt_d"
}

# no module is loading: there is nothing to build on
test_outside_a_load_is_status_2() {
    run 'shlibs.base'
    assert_eq 2 "$RC"
    run 'shlibs.base bash'
    assert_eq 2 "$RC"
}

# the variant starts from its default, then replaces what it wants
test_a_variant_starts_from_its_default() {
    __sbt_lib
    cat > "$__sbt_d/ext" <<'X'
SBT_DEFAULT=1
__sbt_ext() { echo default; }
X
    cat > "$__sbt_d/ext.$SHLIBS_SHELL_INT" <<'X'
shlibs.base
SBT_VARIANT=1
__sbt_ext() { echo variant; }
X
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.import sbt.ext
    assert_eq 1 "${SBT_DEFAULT-}" "the default was sourced"
    assert_eq 1 "${SBT_VARIANT-}" "the variant's own code ran after it"
    assert_out variant 'sbt.ext'
}

# the loader tells the file which module it is, and puts the outer value back
test_the_module_name_is_set_while_loading_and_restored_after() {
    __sbt_lib
    cat > "$__sbt_d/who" <<'X'
SBT_WHO=$SHLIBS_MODULE
__sbt_who() { :; }
X
    local SHLIBS_LIB=$TEST_DIR/lib
    SHLIBS_MODULE=outer __shlibs_load_stem=outer-stem
    shlibs.import sbt.who
    assert_eq sbt.who "${SBT_WHO-}"
    assert_eq outer "$SHLIBS_MODULE"
    assert_eq outer-stem "$__shlibs_load_stem"
    unset SHLIBS_MODULE __shlibs_load_stem
}

# shlibs.base NAME starts from another variant of the same module, not from the default
test_a_named_variant_is_used_instead_of_the_default() {
    __sbt_lib
    cat > "$__sbt_d/chain" <<'X'
SBT_CHAIN_DEFAULT=1
X
    cat > "$__sbt_d/chain.other" <<'X'
SBT_CHAIN_OTHER=1
X
    cat > "$__sbt_d/chain.$SHLIBS_SHELL_INT" <<'X'
shlibs.base other
__sbt_chain() { :; }
X
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.import sbt.chain
    assert_eq 1 "${SBT_CHAIN_OTHER-}"
    assert_empty "${SBT_CHAIN_DEFAULT-}" "the default was not sourced"
}

# a variant may import other modules before it starts from its base: the imports must not make the
# base the wrong file
test_nested_imports_do_not_change_the_base() {
    __sbt_lib
    cat > "$__sbt_d/inner" <<'X'
__sbt_inner() { :; }
X
    cat > "$__sbt_d/outer" <<'X'
SBT_OUTER_DEFAULT=1
__sbt_outer() { :; }
X
    cat > "$__sbt_d/outer.$SHLIBS_SHELL_INT" <<'X'
shlibs.import sbt.inner
shlibs.base
SBT_OUTER_VARIANT=1
X
    local SHLIBS_LIB=$TEST_DIR/lib
    shlibs.import sbt.outer
    assert_eq 1 "${SBT_OUTER_DEFAULT-}"
    assert_eq 1 "${SBT_OUTER_VARIANT-}"
    assert_ok 'shlibs.hasmodule sbt.inner'
}

# status of the file that was sourced
test_the_status_of_the_base_file_is_returned() {
    __sbt_lib
    printf 'return 3\n' > "$__sbt_d/st"
    __shlibs_load_stem=$__sbt_d/st
    run 'shlibs.base'
    assert_eq 3 "$RC"
    unset __shlibs_load_stem
}

test_a_missing_variant_is_status_1() {
    __sbt_lib
    printf ':\n' > "$__sbt_d/miss"
    __shlibs_load_stem=$__sbt_d/miss
    run 'shlibs.base nosuch'
    assert_eq 1 "$RC"
    unset __shlibs_load_stem
}

test_a_variant_that_is_not_a_suffix_is_status_2() {
    __sbt_lib
    printf ':\n' > "$__sbt_d/bad"
    __shlibs_load_stem=$__sbt_d/bad
    run 'shlibs.base "a b"'
    assert_eq 2 "$RC"
    run 'shlibs.base "../x"'
    assert_eq 2 "$RC"
    unset __shlibs_load_stem
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf ':\n' > "$TEST_DIR/perf_base"
    __shlibs_load_stem=$TEST_DIR/perf_base
    assert_perf 250 300 'shlibs.base'
    unset __shlibs_load_stem
}
