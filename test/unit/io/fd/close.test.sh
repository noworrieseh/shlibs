# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: io.fd

test_closes() {
    printf 'a\n' >f
    io.fd.open fd r f
    io.fd.close "$fd"; assert_eq 0 $?
    run "{ read -r l <&$fd; } 2>/dev/null"
    assert_ne 0 "$RC" "closed: the read fails (status 1, or 2 in dash: a redirection error)"
}
test_standard_descriptors_are_left_open() {
    assert_out a 'printf "a\nb\n" | (io.fd.open fd r -; io.fd.close "$fd"; IFS= read -r l; printf %s "$l")' "stdin, from io.fd.open -"
    assert_out still '(io.fd.close 1; printf still)'
    assert_rc 0 'io.fd.close 0'
    assert_rc 0 'io.fd.close 2'
}
test_bad() { assert_rc 2 'io.fd.close x'; assert_rc 2 'io.fd.close'; }

test_perf() {
    : >f
    case $TEST_SHELL in dash) _budget=5000 ;; bash3) _budget=2000 ;; *) _budget=200 ;; esac
    assert_perf "$_budget" 50 'io.fd.open fd r f; io.fd.close "$fd"' 'open and close'
}
