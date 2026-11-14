# import: file.same

test_same() {
    : > f; ln -s f l; ln f h; mkdir d
    assert_ok "file.same f l"
    assert_ok "file.same f h"
    assert_ok "file.same d ./d/"
    assert_fails "file.same f d"
}

test_missing() {
    : > f
    assert_fails "file.same f nosuch"
    assert_rc 2 "file.same f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > f; ln -s f l
    assert_perf 100 500 'file.same f l'
}
