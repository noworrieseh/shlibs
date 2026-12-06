# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: io.fd.readwords
# import: io.fd.open
# import: io.fd.close

# norm WORDS: the words with one space between them, whatever white space separated them
norm() { N=$(printf '%s\n' "$1" | tr -s ' \t\n' '   '); N=${N# }; N=${N% }; }

test_words_and_count() {
    head -c 20000 /dev/urandom >in
    for n in 3 256 257 16384 16385; do
        io.fd.open fd r in
        io.fd.readwords "$fd" "$n" w k; assert_eq 0 $? "$n"
        io.fd.close "$fd"
        assert_eq "$n" "$k" "$n: the count"
        case $w in *'  '*|' '*|*' '|*'
'*) fail "$n: not one space apart: the words must split with eval" ;; esac
        got=$w
        norm "$(dd bs=1 count="$n" <in 2>/dev/null | od -An -v -tu1)"
        assert_eq "$N" "$got" "$n: the same values as od"
    done
}
test_nul() {
    printf 'a\000\000b\377' >in
    io.fd.open fd r in
    io.fd.readwords "$fd" 5 w; assert_eq 0 $?
    io.fd.close "$fd"
    norm "$w"; assert_eq "97 0 0 98 255" "$N"
}
test_end_short_zero() {
    printf 'ab' >in
    io.fd.open fd r in
    io.fd.readwords "$fd" 5 w k; assert_eq 0 $?; assert_eq 2 "$k"
    w=stale; io.fd.readwords "$fd" 5 w k; assert_eq 1 $? "the end"
    assert_eq "" "$w"; assert_eq 0 "$k"
    io.fd.readwords "$fd" 0 w k; assert_eq 0 $? "COUNT 0"; assert_eq 0 "$k"
    io.fd.close "$fd"
}
test_bad() {
    assert_rc 2 'io.fd.readwords x 1 w'
    assert_rc 2 'io.fd.readwords 0 x w'
    assert_rc 2 "io.fd.readwords 0 1 'bad name'"
    assert_rc 2 "io.fd.readwords 0 1 w 'bad name'"
    assert_rc 2 'io.fd.readwords 0 1'
}

test_perf() {
    head -c 16384 /dev/urandom >in
    case $TEST_SHELL in
        bash)  _b5=500  _b16k=50000 ;;
        bash3) _b5=1000 _b16k=100000 ;;
        zsh)   _b5=500  _b16k=50000 ;;
        *)     _b5=10000 _b16k=50000 ;;   # sh: dd | od
    esac
    assert_perf "$_b5" 20 'io.fd.open fd r in; io.fd.readwords "$fd" 5 w; io.fd.close "$fd"' '5 bytes'
    assert_perf "$_b16k" 4 'io.fd.open fd r in; io.fd.readwords "$fd" 16384 w; io.fd.close "$fd"' '16384 bytes'
}
