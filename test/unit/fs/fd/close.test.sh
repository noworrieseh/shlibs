# import: fs.fd

test_closes() {
    printf 'a\n' >f
    fs.fd.open fd r f
    fs.fd.close "$fd"; assert_eq 0 $?
    run "{ read -r l <&$fd; } 2>/dev/null"
    assert_ne 0 "$RC" "closed: the read fails (status 1, or 2 in dash: a redirection error)"
}
test_bad() { assert_rc 2 'fs.fd.close x'; assert_rc 2 'fs.fd.close'; }

test_perf() {
    : >f
    case $TEST_SHELL in sh) _budget=5000 ;; bash3) _budget=2000 ;; *) _budget=200 ;; esac
    assert_perf "$_budget" 50 'fs.fd.open fd r f; fs.fd.close "$fd"' 'open and close'
}
