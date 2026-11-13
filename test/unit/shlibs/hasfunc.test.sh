# import: shlibs.hasfunc

test_function_present() {
    printf 'foo() { :; }\n' > f.sh
    assert_ok 'shlibs.hasfunc f.sh foo'
}

test_function_absent() {
    printf 'foo() { :; }\n' > f.sh
    assert_rc 1 'shlibs.hasfunc f.sh baz'
}
