# import: shlibs.realpath
test_fallback_works() {
    run 'shlibs.realpath /tmp'
    assert_eq "$(cd /tmp && pwd -P)
" "$OUT" "realpath via pwd"
    v=$(shlibs.pwd); assert_eq "$(pwd -P)" "$v" "pwd"
}
