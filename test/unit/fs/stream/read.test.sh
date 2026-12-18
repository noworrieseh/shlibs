# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.stream.open
# import: fs.stream.read
# import: fs.stream.close
# import: data.array
# import: data.array.join
# import: data.array.length
# import: fs.path.realpath

# stream_all FILE CHUNK   read FILE in chunks of CHUNK bytes: SA_GOT is every byte, space separated, and
# SA_RC the status that ended the loop (1 for the end of the file).
stream_all() {
    SA_GOT=
    data.array.isarray A || data.array.global A
    fs.stream.open h "$1" || { SA_RC=open; return 1; }
    while :; do
        fs.stream.read h "$2" A; SA_RC=$?
        [ "$SA_RC" -eq 0 ] || break
        data.array.join A ' ' p
        SA_GOT=${SA_GOT:+$SA_GOT }$p
    done
    fs.stream.close h
}

test_every_chunk_size() {
    head -c 1000 /dev/urandom >rnd
    want=$(od -An -v -tu1 rnd | tr -s ' \n' '  ' | sed 's/^ //; s/ $//')
    for c in 7 64 65 100 999 1000 1001 8192; do
        stream_all rnd "$c"
        assert_eq "$want" "$SA_GOT" "chunk $c"
        assert_eq 1 "$SA_RC" "chunk $c ends at the end of the file"
    done
}

test_reads_and_the_end() {
    data.array.global A
    printf 0123456789 >ten
    fs.stream.open h ten
    fs.stream.read h 4 A; assert_eq 0 $?
    data.array.join A ' ' p; assert_eq "48 49 50 51" "$p"
    fs.stream.read h 4 A; assert_eq 0 $?
    data.array.join A ' ' p; assert_eq "52 53 54 55" "$p"
    fs.stream.read h 4 A; assert_eq 0 $?
    data.array.join A ' ' p; assert_eq "56 57" "$p" "the last chunk is short"
    assert_rc 1 "fs.stream.read h 4 A"
    data.array.length A n; assert_eq 0 "$n" "the array is emptied at the end"
    assert_rc 1 "fs.stream.read h 4 A"
}

test_nuls_and_high_bytes() {
    printf 'a\0b\351\n\0' >bin
    for c in 2 6 100; do
        stream_all bin "$c"
        assert_eq "97 0 98 233 10 0" "$SA_GOT" "chunk $c"
    done
}

test_empty_file() {
    data.array.global A
    : >empty
    fs.stream.open h empty; assert_eq 0 $?
    fs.path.realpath empty rp
    assert_eq "0 0 $rp" "$h"
    assert_rc 1 "fs.stream.read h 8 A"
    data.array.length A n; assert_eq 0 "$n"
}

test_handle_is_a_cursor() {
    data.array.global A
    printf 0123456789 >ten
    fs.stream.open h ten
    h2=$h
    fs.stream.read h 5 A
    fs.stream.read h2 3 A; data.array.join A ' ' p; assert_eq "48 49 50" "$p" "a copy starts at the old position"
    fs.stream.read h 5 A; data.array.join A ' ' p; assert_eq "53 54 55 56 57" "$p"
}

test_count_with_leading_zeros() {
    data.array.global A
    printf abc >f
    fs.stream.open h f
    fs.stream.read h 0004 A; assert_eq 0 $?
    data.array.join A ' ' p; assert_eq "97 98 99" "$p"
}

test_relative_path_survives_cd() {
    data.array.global A
    mkdir sub; printf abc >sub/f
    fs.stream.open h sub/f
    cd / || return 0
    fs.stream.read h 8 A; assert_eq 0 $?
    cd "$TEST_DIR"
    data.array.join A ' ' p; assert_eq "97 98 99" "$p"
}

test_odd_file_names() {
    data.array.global A
    printf xyz >'a b'; printf pq >-dash
    stream_all 'a b' 2; assert_eq "120 121 122" "$SA_GOT"
    stream_all -dash 2; assert_eq "112 113" "$SA_GOT"
}

test_truncated_file_is_status_3() {
    data.array.global A
    printf 0123456789 >g
    fs.stream.open h g
    fs.path.realpath g rp
    printf 012 >g
    assert_rc 3 "fs.stream.read h 4 A"
    data.array.length A n; assert_eq 0 "$n"
    assert_eq "0 10 $rp" "$h" "the handle stays where it was"
    rm g
    assert_rc 3 "fs.stream.read h 4 A" "a removed file"
}

test_bytes_added_after_open_are_ignored() {
    data.array.global A
    printf 0123 >g
    fs.stream.open h g
    printf 456789 >>g
    fs.stream.read h 100 A; assert_eq 0 $?
    data.array.length A n; assert_eq 4 "$n"
    assert_rc 1 "fs.stream.read h 100 A"
}

test_bad_arguments() {
    data.array.global A
    printf abc >f
    fs.stream.open h f
    assert_rc 2 "fs.stream.read h 0 A"
    assert_rc 2 "fs.stream.read h -1 A"
    assert_rc 2 "fs.stream.read h x A"
    assert_rc 2 "fs.stream.read h '' A"
    assert_rc 2 "fs.stream.read h 1234567890123456 A" "16 digits"
    assert_rc 2 "fs.stream.read h 4"
    assert_rc 2 "fs.stream.read h 4 A extra"
    assert_rc 2 "fs.stream.read 'bad name' 4 A"
    assert_rc 2 "fs.stream.read h 4 'bad name'"
    assert_rc 2 "fs.stream.read h 4 notanarray" "ARRAYVAR must be a data.array"
}

test_bad_handles() {
    data.array.global A
    for bad in '' junk '0 3' 'a 3 /x' '0 b /x' '00 3 /x' '0 03 /x' '0 3 ' '1234567890123456 3 /x'; do
        h=$bad
        assert_rc 2 "fs.stream.read h 4 A" "handle [$bad]"
    done
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global A
    head -c 64 /dev/urandom >p
    case $TEST_SHELL in
        dash) _budget=30000 ;;     # dash: one subshell, one od, and 64 proxy pushes
        bash3) _budget=15000 ;;
        *) _budget=10000 ;;      # one subshell and one od process (about 3 ms)
    esac
    assert_perf "$_budget" 20 'h="0 64 $PWD/p"; fs.stream.read h 64 A' 'one 64-byte chunk'
}

# A chunk far into a file costs what one at the start costs: dd skip seeks, where BSD od -j reads and
# discards up to the offset (about 140 ms for 8 MB on macOS; IO.md section 4.4).
test_perf_far_chunk() {
    dd if=/dev/zero of=big bs=1048576 count=8 2>/dev/null
    data.array.local A
    # a dd, an od and str.words of 8 KB.  sh: str.words into a data.array costs about 90 ms for 8 KB under
    # dash (one variable per byte), so the seek is checked by the other shells (the same dd and od).
    case $TEST_SHELL in dash) _budget=500000 ;; *) _budget=25000 ;; esac
    assert_perf "$_budget" 5 'h="8380416 8388608 $PWD/big"; fs.stream.read h 8192 A' 'the last 8 KB of 8 MB'
}
# An offset that is not a multiple of COUNT takes od -j; the bytes must be the same either way.
test_unaligned_offset() {
    data.array.local A
    head -c 3000 /dev/urandom >f
    h="1001 3000 $PWD/f"; fs.stream.read h 500 A; assert_eq 0 $?
    data.array.join A ' ' got
    data.array.local W; str.words "$(dd bs=1 skip=1001 count=500 <f 2>/dev/null | od -An -v -tu1)" W
    data.array.join W ' ' want
    assert_eq "$want" "$got"
}
