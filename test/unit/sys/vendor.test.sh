# import: sys.vendor

test_names_a_vendor() {
    xfail_on "all" "the function is named __os_vendor, so the sys.vendor alias points at nothing"
    run 'sys.vendor'
    assert_eq 0 "$RC"
    assert_nonempty "$OUTL"
}

test_apple_on_macos() {
    xfail_on "all" "the function is named __os_vendor, so the sys.vendor alias points at nothing"
    [ "$(uname -s)" = Darwin ] || return 0
    assert_out apple 'sys.vendor'
}

# ---- performance ------------------------------------------------------------

# Budget is a guess until the alias works.
test_perf() {
    xfail_on "all" "the function is named __os_vendor, so the sys.vendor alias points at nothing"
    assert_perf 5000 10 'sys.vendor'
}
