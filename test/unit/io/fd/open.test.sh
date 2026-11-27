# import: io.fd

test_read_and_write() {
    printf 'one\ntwo\n' >f
    io.fd.open fd r f; assert_eq 0 $?
    IFS= read -r l <&"$fd"; assert_eq one "$l"
    io.fd.close "$fd"
    : >w
    io.fd.open fd w w; assert_eq 0 $?
    printf 'x' >&"$fd"; io.fd.close "$fd"
    assert_eq x "$(cat w)"
}
test_two_at_once() {
    printf 'a\n' >a; printf 'b\n' >b
    io.fd.open x r a; io.fd.open y r b
    assert_ne "$x" "$y" "two descriptors"
    IFS= read -r l <&"$y"; assert_eq b "$l"
    io.fd.close "$x"; io.fd.close "$y"
}
test_failures() {
    assert_rc 1 'io.fd.open fd r nofile'
    assert_rc 1 'io.fd.open fd w nofile' "writing needs an existing file"
    : >f
    assert_rc 2 'io.fd.open fd x f'
    assert_rc 2 "io.fd.open 'bad name' r f"
    assert_rc 2 'io.fd.open fd r'
}

test_perf() {
    : >f
    case $TEST_SHELL in sh) _budget=5000 ;; bash3) _budget=2000 ;; *) _budget=200 ;; esac   # sh: a subshell a probe
    assert_perf "$_budget" 50 'io.fd.open fd r f; io.fd.close "$fd"' 'open and close'
}
