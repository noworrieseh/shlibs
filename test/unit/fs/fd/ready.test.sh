# import: fs.fd

test_data_waiting() {
    printf 'a\n' >f
    fs.fd.open fd r f
    fs.fd.ready "$fd"; rc=$?
    fs.fd.close "$fd"
    case $TEST_SHELL in
        sh|bash3) assert_eq 1 "$rc" "this shell cannot tell" ;;
        *) assert_eq 0 "$rc" "a file is always ready" ;;
    esac
}
test_bad() { assert_rc 2 'fs.fd.ready x'; }

test_perf() {
    : >f; fs.fd.open fd r f
    assert_perf 300 100 "fs.fd.ready $fd"
    fs.fd.close "$fd"
}
