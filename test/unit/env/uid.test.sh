# import: env.uid

test_uid() {
    env.uid u
    assert_eq "$(id -u)" "$u"
    assert_out "$(id -u)" "env.uid"
    assert_rc 2 "env.uid 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'env.uid u'
}
