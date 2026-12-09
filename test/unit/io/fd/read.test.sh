# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: io.fd.read
# import: io.fd.open
# import: io.fd.close
# import: proc.popen
# import: proc.wait
# import: data.array
# import: str.words
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

# want FILE COUNT OFFSET: the byte values od gives for COUNT bytes of FILE from OFFSET, one space apart
want() {
    data.array.local __w
    str.words "$(dd bs=1 skip="${3:-0}" count="$2" <"$1" 2>/dev/null | od -An -v -tu1)" __w
    data.array.join __w ' ' W
}
got() { data.array.join B ' ' G; }

# Sizes around each shell's switch (256 in bash, 16384 in zsh), NULs and bytes above 127 included,
# and the byte after them left in the file for the next read.
test_counts_and_rest() {
    data.array.local B
    head -c 20000 /dev/urandom >in
    for n in 1 5 255 256 257 1000 16383 16384 16385; do
        io.fd.open fd r in
        io.fd.read "$fd" "$n" B; assert_eq 0 $? "$n bytes"
        got; want in "$n"; assert_eq "$W" "$G" "$n bytes, the same as od"
        io.fd.read "$fd" 1 B
        got; want in 1 "$n"; assert_eq "$W" "$G" "$n: the next byte is still there"
        io.fd.close "$fd"
    done
}
test_nul_and_high_bytes() {
    data.array.local B
    printf '\000ab\000\000\200\377c\000' >in
    io.fd.open fd r in
    io.fd.read "$fd" 9 B; assert_eq 0 $?
    io.fd.close "$fd"
    assert_eq "0|97|98|0|0|128|255|99|0|" "$(contents B)"
}
test_bytes_not_characters() {
    data.array.local B
    printf '\303\251\303\251x' >in                      # two UTF-8 characters, five bytes
    LC_ALL=en_US.UTF-8; export LC_ALL
    io.fd.open fd r in
    io.fd.read "$fd" 3 B; assert_eq 0 $?
    io.fd.close "$fd"
    assert_eq "195|169|195|" "$(contents B)" "COUNT is bytes whatever the locale"
}
test_end_and_short() {
    data.array.local B
    printf 'abc' >in
    io.fd.open fd r in
    io.fd.read "$fd" 10 B; assert_eq 0 $? "fewer than COUNT: the end, but bytes came"
    assert_eq "97|98|99|" "$(contents B)"
    io.fd.read "$fd" 10 B; assert_eq 1 $? "nothing left"
    assert_eq "" "$(contents B)" "the array is emptied at the end"
    io.fd.close "$fd"
    : >empty; io.fd.open fd r empty
    data.array.fill B 1 2 3
    io.fd.read "$fd" 300 B; assert_eq 1 $? "an empty file, above bash's switch"
    assert_eq "" "$(contents B)"
    io.fd.close "$fd"
}
test_zero_count() {
    data.array.local B
    data.array.fill B 7
    printf 'x' >in; io.fd.open fd r in
    io.fd.read "$fd" 0 B; assert_eq 0 $?
    assert_eq "" "$(contents B)"
    io.fd.read "$fd" 00 B; assert_eq 0 $? "leading zeros"
    io.fd.read "$fd" 1 B; assert_eq "120|" "$(contents B)" "nothing was taken"
    io.fd.close "$fd"
}
# A FIFO whose writer sends half, then the rest a second later: the read waits for COUNT.  (proc.popen:
# its writer cannot exit while the open of the FIFO is still returning.)
_slow_writer() { printf 'abc'; sleep 1; head -c $(($1 - 3)) /dev/zero; printf 'Z'; }
test_slow_writer() {
    data.array.local B
    command -v mkfifo >/dev/null 2>&1 || { skip_on "$TEST_SHELL" 'mkfifo is needed'; return 0; }
    for n in 6 600; do
        proc.popen fd _h _slow_writer "$n"
        io.fd.read "$fd" "$n" B; assert_eq 0 $? "$n"
        data.array.length B len; assert_eq "$n" "$len" "$n bytes across two writes"
        io.fd.read "$fd" 5 B; assert_eq "90|" "$(contents B)" "$n: only the last byte was left"
        io.fd.close "$fd"; proc.wait "$_h"
    done
}
test_bad() {
    data.array.local B
    printf 'x' >in; io.fd.open fd r in
    assert_rc 2 'io.fd.read "$fd" 1 notarray'
    assert_rc 2 'io.fd.read x 1 B'
    assert_rc 2 'io.fd.read "$fd" -1 B'
    assert_rc 2 'io.fd.read "$fd" 1'
    assert_rc 2 'io.fd.read "$fd" 1 B extra'
    io.fd.close "$fd"
}

test_perf() {
    data.array.local B
    head -c 16384 /dev/urandom >in
    # (budgets: about 4 times the cost measured on an M2 Pro; the process-based reads cost a dd and od)
    case $TEST_SHELL in
        bash)  _b5=1000  _b256=10000 _b16k=50000 ;;
        bash3) _b5=2500  _b256=25000 _b16k=250000 ;;
        zsh)   _b5=500   _b256=2500  _b16k=50000 ;;
        *)     _b5=10000 _b256=25000 _b16k=2500000 ;;   # sh: dd | od, then str.words into a data.array
    esac
    assert_perf "$_b5" 20 'io.fd.open fd r in; io.fd.read "$fd" 5 B; io.fd.close "$fd"' '5 bytes'
    assert_perf "$_b256" 10 'io.fd.open fd r in; io.fd.read "$fd" 256 B; io.fd.close "$fd"' '256 bytes'
    assert_perf "$_b16k" 2 'io.fd.open fd r in; io.fd.read "$fd" 16384 B; io.fd.close "$fd"' '16384 bytes'
}
