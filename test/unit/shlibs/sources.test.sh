# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.list
# import: shlibs.remove
# import: shlibs.clean
# Directories in SHLIBS_SOURCES are read in place, next to the library root, and never copied into it (see
# the store functions in lib/shlibs/exists).  Every test builds throwaway roots under $TEST_DIR:
#   lib    the library root (SHLIBS_LIB)
#   srcA   the first source
#   srcB   the second source
# and uses module names of its own, because an imported module stays imported for the rest of the file.

__ssr_sources() {
    SHLIBS_SOURCES="$TEST_DIR/srcA
$TEST_DIR/srcB"
}

# __ssr_mod ROOT PKG NAME TEXT [SUFFIX]   a module that says TEXT when called: ROOT/PKG/NAME[.SUFFIX]
__ssr_mod() {
    mkdir -p "$1/$2"
    printf '__%s_%s() { echo %s; }\n' "$2" "$3" "$4" > "$1/$2/$3${5:+.$5}"
}

test_a_module_is_imported_from_a_source_and_not_copied() {
    __ssr_mod "$TEST_DIR/srcA" pa m1 from-A
    mkdir -p lib
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.import pa.m1
    assert_out from-A 'pa.m1'
    assert_no_file "$TEST_DIR/lib/pa"
}

test_the_library_root_comes_before_the_sources() {
    __ssr_mod "$TEST_DIR/lib" pb m1 from-root
    __ssr_mod "$TEST_DIR/srcA" pb m1 from-A
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.import pb.m1
    assert_out from-root 'pb.m1'
}

test_the_sources_are_searched_in_the_order_listed() {
    __ssr_mod "$TEST_DIR/srcB" pc m1 from-B
    __ssr_mod "$TEST_DIR/srcA" pc m1 from-A
    __ssr_mod "$TEST_DIR/srcB" pc m2 only-B
    mkdir -p lib
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.import pc.m1 pc.m2
    assert_out from-A 'pc.m1'
    assert_out only-B 'pc.m2'
}

# one module's files all come from one root: the variants of another root do not mix in
test_a_module_is_taken_whole_from_the_first_root_that_holds_it() {
    __ssr_mod "$TEST_DIR/lib" pd m1 root-default
    __ssr_mod "$TEST_DIR/srcA" pd m1 A-variant "$SHLIBS_SHELL_INT"
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.import pd.m1
    assert_out root-default 'pd.m1'
}

# the variant of a source and the default beside it: shlibs.base finds the default in the same root
test_a_variant_starts_from_the_default_of_its_own_root() {
    __ssr_mod "$TEST_DIR/srcA" pe m1 A-default
    cat > "$TEST_DIR/srcA/pe/m1.$SHLIBS_SHELL_INT" <<'X'
shlibs.base
PE_VARIANT=1
X
    mkdir -p lib
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.import pe.m1
    assert_eq 1 "${PE_VARIANT-}" "the variant of the source ran"
    assert_out A-default 'pe.m1'
}

# a package may be split between roots, module by module
test_a_package_may_be_split_between_roots() {
    __ssr_mod "$TEST_DIR/lib" pf m1 in-root
    __ssr_mod "$TEST_DIR/srcA" pf m2 in-A
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.import pf.m1 pf.m2
    assert_out in-root 'pf.m1'
    assert_out in-A 'pf.m2'
}

# the loader names the file as the library does, whichever root it is in: no root in the name
test_the_module_file_is_named_relative_to_its_root() {
    mkdir -p srcA/pg lib
    printf 'PG_FILE=$SHLIBS_MODULE_FILE\n__pg_m1() { :; }\n' > srcA/pg/m1
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.import pg.m1
    assert_eq pg/m1 "${PG_FILE-}"
}

test_exists_text_and_path_see_the_sources() {
    __ssr_mod "$TEST_DIR/srcB" ph m1 from-B
    mkdir -p lib
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.exists ph.m1 k
    assert_eq "0 module" "$? $k"
    shlibs.exists ph k
    assert_eq "0 package" "$? $k"
    shlibs.text ph.m1 t
    assert_eq "__ph_m1() { echo from-B; }
" "$t"
    shlibs.path ph.m1 f
    assert_eq "$TEST_DIR/srcB/ph/m1" "$f"
}

test_list_is_the_union_each_name_once_root_first() {
    mkdir -p lib/aa lib/bb srcA/bb srcA/cc srcB/dd srcB/aa
    : > srcA/file
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.list l
    assert_eq "aa
bb
cc
dd" "$l"
}

# what only a source holds is not the library's to delete
test_remove_does_not_touch_a_source() {
    shlibs.import ext.fs.remove
    __ssr_mod "$TEST_DIR/srcA" pi m1 from-A
    __ssr_mod "$TEST_DIR/srcA" pi m2 from-A
    __ssr_mod "$TEST_DIR/lib" pi m2 from-root
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.remove pi.m1
    assert_eq 1 "$?"
    assert_file "$TEST_DIR/srcA/pi/m1"
    shlibs.remove pi.m2
    assert_eq 0 "$?"
    assert_no_file "$TEST_DIR/lib/pi/m2"
    assert_file "$TEST_DIR/srcA/pi/m2"
    shlibs.exists pi.m2 k
    assert_eq "0 module" "$? $k" "the source's module is still there"
}

test_clean_leaves_the_sources() {
    shlibs.import ext.fs.remove
    __ssr_mod "$TEST_DIR/srcA" pj m1 from-A
    __ssr_mod "$TEST_DIR/lib" pj m2 from-root
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.clean
    assert_eq 0 "$?"
    assert_no_file "$TEST_DIR/lib"
    assert_file "$TEST_DIR/srcA/pj/m1"
}

# an http entry is fetched by install into the root, not searched; empty lines and a closing / are fine
test_http_entries_and_blank_lines_are_skipped_and_a_closing_slash_is_ignored() {
    __ssr_mod "$TEST_DIR/srcA" pk m1 from-A
    mkdir -p lib
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES="http://localhost:1/nothing

$TEST_DIR/srcA/
"
    shlibs.import pk.m1
    assert_out from-A 'pk.m1'
}

# a root the same as SHLIBS_LIB is not a second root
test_a_source_that_is_the_library_root_is_not_searched_twice() {
    __ssr_mod "$TEST_DIR/lib" pl m1 from-root
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES=$TEST_DIR/lib
    __shlibs_store_dirs_parse
    assert_empty "$__shlibs_store_dirs"
    shlibs.import pl.m1
    assert_out from-root 'pl.m1'
}

# the parsed directories follow SHLIBS_SOURCES and SHLIBS_LIB when either changes
test_a_change_of_sources_is_noticed() {
    __ssr_mod "$TEST_DIR/srcA" pm m1 from-A
    mkdir -p lib
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES
    __ssr_sources
    shlibs.exists pm.m1
    assert_eq 0 "$?"
    SHLIBS_SOURCES=
    shlibs.exists pm.m1
    assert_eq 1 "$?"
    SHLIBS_SOURCES=$TEST_DIR/srcA
    shlibs.exists pm.m1
    assert_eq 0 "$?"
}

test_without_sources_only_the_root_is_searched() {
    __ssr_mod "$TEST_DIR/srcA" pn m1 from-A
    mkdir -p lib
    local SHLIBS_LIB=$TEST_DIR/lib
    local SHLIBS_SOURCES=
    shlibs.exists pn.m1
    assert_eq 1 "$?"
}
