# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: io.fd.copyall
# import: io.fd.copy
# import: io.fd.open
# import: io.fd.close
# import: proc.popen
# import: proc.wait

# Sizes around bash's switch to cat (4096) and zsh's 64 KB step, NULs included.
test_whole_file() {
    head -c 140000 /dev/urandom >big
    for n in 0 1 4095 4096 4097 65536 65537 140000; do
        head -c "$n" big >in
        io.fd.open fd r in
        io.fd.copyall "$fd" >got; rc=$?
        io.fd.close "$fd"
        assert_eq 0 "$rc" "$n"
        assert_ok "cmp -s in got" "$n bytes, byte for byte"
    done
}
# What io.fd.copy left on the descriptor is what copyall copies.
test_the_rest_after_a_read() {
    head -c 10000 /dev/urandom >in; : >got
    io.fd.open fd r in
    io.fd.copy "$fd" 300 >>got
    io.fd.copyall "$fd" >>got; assert_eq 0 $?
    io.fd.copyall "$fd" >>got; assert_eq 0 $? "at the end already"
    io.fd.close "$fd"
    assert_ok "cmp -s in got"
}
test_nul() {
    printf '\000a\000\000b\377\000' >in
    io.fd.open fd r in
    io.fd.copyall "$fd" >got; assert_eq 0 $?
    io.fd.close "$fd"
    assert_ok "cmp -s in got"
}
# A pipe that the writer fills slowly and then closes: everything, up to the close.  (proc.popen:
# its writer cannot exit while the open of the FIFO is still returning.)
_slow_writer() { printf 'abc'; sleep 1; printf 'def'; cat tail_part; }
test_slow_writer() {
    command -v mkfifo >/dev/null 2>&1 || { skip_on "$TEST_SHELL" 'mkfifo is needed'; return 0; }
    head -c 6000 /dev/urandom >tail_part
    proc.popen fd _h _slow_writer
    io.fd.copyall "$fd" >got; rc=$?
    io.fd.close "$fd"; proc.wait "$_h"
    assert_eq 0 "$rc"
    { printf abcdef; cat tail_part; } >want
    assert_ok "cmp -s want got" "everything the writer sent"
}
test_bad() {
    assert_rc 2 'io.fd.copyall'
    assert_rc 2 'io.fd.copyall x'
    assert_rc 2 'io.fd.copyall 0 1'
}

test_perf() {
    head -c 100 /dev/urandom >small
    head -c 65536 /dev/urandom >big
    case $TEST_SHELL in
        bash|bash3) _small=2000 _big=15000 ;;   # read -n for 100 bytes; 4096 bytes, then a cat
        zsh)        _small=1000 _big=6000 ;;    # read -k, no process
        *)          _small=15000 _big=15000 ;;  # sh: one cat
    esac
    assert_perf "$_small" 20 'io.fd.open fd r small; io.fd.copyall "$fd" >got; io.fd.close "$fd"' '100 bytes'
    assert_perf "$_big" 10 'io.fd.open fd r big; io.fd.copyall "$fd" >got; io.fd.close "$fd"' '64 KB'
}
