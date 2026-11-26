# import: fs.fd

test_read_and_write() {
    printf 'one\ntwo\n' >f
    fs.fd.open fd r f; assert_eq 0 $?
    IFS= read -r l <&"$fd"; assert_eq one "$l"
    fs.fd.close "$fd"
    : >w
    fs.fd.open fd w w; assert_eq 0 $?
    printf 'x' >&"$fd"; fs.fd.close "$fd"
    assert_eq x "$(cat w)"
}
test_two_at_once() {
    printf 'a\n' >a; printf 'b\n' >b
    fs.fd.open x r a; fs.fd.open y r b
    assert_ne "$x" "$y" "two descriptors"
    IFS= read -r l <&"$y"; assert_eq b "$l"
    fs.fd.close "$x"; fs.fd.close "$y"
}
test_failures() {
    assert_rc 1 'fs.fd.open fd r nofile'
    assert_rc 1 'fs.fd.open fd w nofile' "writing needs an existing file"
    : >f
    assert_rc 2 'fs.fd.open fd x f'
    assert_rc 2 "fs.fd.open 'bad name' r f"
    assert_rc 2 'fs.fd.open fd r'
}

test_perf() {
    : >f
    case $TEST_SHELL in sh) _budget=5000 ;; bash3) _budget=2000 ;; *) _budget=200 ;; esac   # sh: a subshell a probe
    assert_perf "$_budget" 50 'fs.fd.open fd r f; fs.fd.close "$fd"' 'open and close'
}
