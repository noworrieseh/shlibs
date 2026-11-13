# import: shlibs.getfunc

test_lists_functions_defined_by_a_file() {
    printf 'foo() { :; }\nbar() { :; }\n' > f.sh
    run 'shlibs.getfunc f.sh'
    assert_contains "$OUT" foo
    assert_contains "$OUT" bar
}

test_file_without_functions() {
    echo 'X=1' > g.sh
    run 'shlibs.getfunc g.sh'
    assert_empty "$OUTL"
}
