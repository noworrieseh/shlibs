# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: io.fd.copy
# import: io.fd.open
# import: io.fd.close
# import: proc.popen
# import: proc.wait

# Sizes around bash's switch (4096) and dd's 64 KB step, NULs included, the rest left in the file.
test_counts_and_rest() {
    head -c 70000 /dev/urandom >in
    for n in 1 300 4096 4097 65536 65537 70000; do
        : >got
        io.fd.open fd r in
        io.fd.copy "$fd" "$n" k >>got; assert_eq 0 $? "$n"
        assert_eq "$n" "$k" "$n: the count copied"
        dd bs=1 count="$n" <in >want 2>/dev/null
        assert_ok "cmp -s want got" "$n bytes, byte for byte"
        if [ "$n" -lt 70000 ]; then
            io.fd.copy "$fd" 1 >next; dd bs=1 skip="$n" count=1 <in >wnext 2>/dev/null
            assert_ok "cmp -s wnext next" "$n: nothing past them was taken"
        fi
        io.fd.close "$fd"
    done
}
test_nul() {
    printf '\000a\000\000b\377\000' >in; : >got
    io.fd.open fd r in
    io.fd.copy "$fd" 7 >>got; assert_eq 0 $?
    io.fd.close "$fd"
    assert_ok "cmp -s in got"
}
test_short_and_end() {
    printf 'abc' >in; : >got
    io.fd.open fd r in
    io.fd.copy "$fd" 10 k >>got; assert_eq 0 $? "some came"
    assert_eq 3 "$k"; assert_eq abc "$(cat got)" "what came is written"
    io.fd.copy "$fd" 10 k >>got; assert_eq 1 $? "the end"
    assert_eq 0 "$k"
    io.fd.copy "$fd" 5000 k >>got; assert_eq 1 $? "the end, above bash's switch"
    io.fd.close "$fd"
    io.fd.copy 0 0 k </dev/null; assert_eq 0 $? "COUNT 0"; assert_eq 0 "$k"
}
# dd writes through a duplicate of standard output on descriptor 4, or 5 when the source is 4.
test_source_on_4() {
    printf 'hello' >in; : >got
    exec 4<in
    io.fd.copy 4 5 k >>got; rc=$?
    exec 4<&-
    assert_eq 0 "$rc"; assert_eq hello "$(cat got)"
    head -c 5000 /dev/zero >in; : >got
    exec 4<in
    io.fd.copy 4 5000 k >>got; rc=$?
    exec 4<&-
    assert_eq 0 "$rc" "the dd loop"; assert_eq 5000 "$k"
}
# (proc.popen: its writer cannot exit while the open of the FIFO is still returning)
_slow_writer() { printf 'abc'; sleep 1; printf 'defZ'; }
test_slow_writer() {
    command -v mkfifo >/dev/null 2>&1 || { skip_on "$TEST_SHELL" 'mkfifo is needed'; return 0; }
    proc.popen fd _h _slow_writer
    : >got
    io.fd.copy "$fd" 6 k >>got; assert_eq 0 $?
    io.fd.copy "$fd" 6 >rest
    io.fd.close "$fd"; proc.wait "$_h"
    assert_eq abcdef "$(cat got)" "the copy waited for COUNT"
    assert_eq Z "$(cat rest)"
}
test_bad() {
    assert_rc 2 'io.fd.copy x 1'
    assert_rc 2 'io.fd.copy 0 y'
    assert_rc 2 'io.fd.copy 0'
    assert_rc 2 "io.fd.copy 0 1 'bad name'"
}

test_perf() {
    head -c 8192 /dev/urandom >in
    case $TEST_SHELL in
        bash|bash3) _small=2500 _big=25000 ;;   # read -n up to 4096, a dd above
        zsh)        _small=1000 _big=2500 ;;
        *)          _small=25000 _big=25000 ;;  # sh: a dd and a subshell per read
    esac
    assert_perf "$_small" 20 ': >got; io.fd.open fd r in; io.fd.copy "$fd" 100 >>got; io.fd.close "$fd"' '100 bytes'
    assert_perf "$_big" 10 ': >got; io.fd.open fd r in; io.fd.copy "$fd" 8192 >>got; io.fd.close "$fd"' '8192 bytes'
}
