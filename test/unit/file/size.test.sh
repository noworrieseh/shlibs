# import: file.size

test_size() {
    printf 'hello' > f
    file.size f n
    assert_eq 5 "$n"
    assert_out 5 "file.size f"
}

test_failures() {
    assert_rc 1 "file.size nosuch"
    assert_rc 1 "file.size ''"
    : > f
    assert_rc 2 "file.size f 'bad name'"
}

# ---- performance ------------------------------------------------------------

# one stat process (none in zsh)
test_perf() {
    printf 'x' > f
    case $TEST_SHELL in zsh) _b=250 ;; *) _b=25000 ;; esac
    assert_perf "$_b" 20 'file.size f v'
}
