# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.md5
# import: fs.file.sha256
# import: data.bytes.tohex
# import: data.array
# import: proc.latch
# import: proc.wait

# fs.file.hash is the engine behind fs.file.md5, .sha1, .sha256 and .sha384 (each has its own test for
# sizes, NUL and high bytes against an independent tool); these tests are about the dispatcher.  Only the
# md5 and sha256 packages are imported here, which the tests of an algorithm that is not loaded rely on.

test_the_digest_of_abc_by_algorithm() {
    data.array.local O
    printf abc >f
    fs.file.hash md5 f O; assert_eq 0 $?
    assert_eq 900150983cd24fb0d6963f7d28e17f72 "$(data.bytes.tohex O)"
    fs.file.hash sha256 f O; assert_eq 0 $?
    assert_eq ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad "$(data.bytes.tohex O)"
}

test_the_named_forms_are_the_same_call() {
    data.array.local A B
    printf 'some bytes' >f
    fs.file.md5 f A
    fs.file.hash md5 f B
    assert_eq "$(data.bytes.tohex A)" "$(data.bytes.tohex B)"
    fs.file.sha256 f A
    fs.file.hash sha256 f B
    assert_eq "$(data.bytes.tohex A)" "$(data.bytes.tohex B)"
}

test_output_array_is_replaced() {
    data.array.local O
    data.array.fill O 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9 9
    printf abc >f
    fs.file.hash md5 f O
    data.array.length O n; assert_eq 16 "$n"
}

test_standard_input_for_every_algorithm() {
    data.array.local O
    assert_out 900150983cd24fb0d6963f7d28e17f72 "printf abc | (fs.file.hash md5 - O; data.bytes.tohex O)"
    assert_out ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad "printf abc | (fs.file.sha256 - O; data.bytes.tohex O)"
}

test_a_symlink_is_followed() {
    data.array.local O
    printf abc >f
    ln -s f l
    fs.file.hash md5 l O; assert_eq 0 $?
    assert_eq 900150983cd24fb0d6963f7d28e17f72 "$(data.bytes.tohex O)"
}

test_what_cannot_be_opened_is_status_1() {
    data.array.local O
    data.array.fill O 1 2 3
    assert_rc 1 'fs.file.hash md5 nofile O'
    mkdir d; assert_rc 1 'fs.file.hash md5 d O' "a directory is not hashed as an empty file"
    ln -s nofile dangling; assert_rc 1 'fs.file.hash md5 dangling O'
    assert_rc 1 'fs.file.hash md5 - O <&-' "standard input closed"
    data.array.length O n; assert_eq 3 "$n" "OUTARRAY left alone"
}

test_a_device_or_a_fifo_is_read_like_a_file() {
    data.array.local O
    fs.file.hash md5 /dev/null O; assert_eq 0 $? "a device"
    assert_eq d41d8cd98f00b204e9800998ecf8427e "$(data.bytes.tohex O)"
    command -v mkfifo >/dev/null 2>&1 || return 0
    mkfifo p
    # the writer holds a latch until the hash has opened and read the FIFO: its exit (SIGCHLD) must not come while
    # the reader's open is still returning (bash 3.2 fails such an open with EINTR, bash 5 restarts it and waits
    # forever).  It used to stay 0.3 s after writing, which a busy host can outlast.  (proc.popen is the same with a
    # descriptor; fs.file.hash takes a path.)
    proc.latch.hold "$TEST_DIR/go" _go
    ( printf abc >p; proc.latch.wait "$_go" ) &
    _w=$!
    t_track "$_w"
    fs.file.hash md5 p O; assert_eq 0 $? "a FIFO, read until its writer closes it"
    proc.latch.release "$TEST_DIR/go"; proc.wait "$_w"; proc.latch.drop "$_go" "$TEST_DIR/go"
    assert_eq 900150983cd24fb0d6963f7d28e17f72 "$(data.bytes.tohex O)"
}

test_standard_input_is_left_open() {
    data.array.local O
    assert_out open 'printf abc | (fs.file.hash md5 - O; true 2>/dev/null 9<&0 && printf open)'
}

test_a_file_that_cannot_be_read_is_status_1() {
    data.array.local O
    printf abc >n; chmod 000 n
    if [ -r n ]; then return 0; fi      # root reads anything
    assert_rc 1 'fs.file.hash md5 n O'
}

test_an_empty_file() {
    data.array.local O
    : >f
    fs.file.hash md5 f O; assert_eq 0 $?
    assert_eq d41d8cd98f00b204e9800998ecf8427e "$(data.bytes.tohex O)"
}

test_an_algorithm_that_is_not_a_name_is_status_2() {
    data.array.local O
    : >f
    for a in '' MD5 Sha256 'md5;touch pwned' 'md 5' md5. .md5 ../md5 'md5$(touch pwned)' '*'; do
        fs.file.hash "$a" f O; assert_eq 2 $? "ALGO [$a]"
    done
    if [ -e pwned ]; then fail "an ALGO was executed"; fi
}

test_an_algorithm_that_is_not_loaded_is_status_2() {
    data.array.local O
    : >f
    data.array.fill O 1 2 3
    fs.file.hash sha1 f O; assert_eq 2 $? "a real hash, whose package this test did not import"
    fs.file.hash nosuchhash f O; assert_eq 2 $?
    printf x | fs.file.hash sha1 - O; assert_eq 2 $? "also for standard input"
    data.array.length O n; assert_eq 3 "$n" "OUTARRAY left alone"
}

test_bad_arguments() {
    data.array.local O
    : >f
    assert_rc 2 'fs.file.hash'
    assert_rc 2 'fs.file.hash md5'
    assert_rc 2 'fs.file.hash md5 f'
    assert_rc 2 'fs.file.hash md5 f O extra'
    assert_rc 2 'fs.file.hash md5 f notarray'
    assert_rc 2 "fs.file.hash md5 f 'bad name'"
    assert_rc 2 "fs.file.hash md5 f ''"
}

test_a_descriptor_is_not_left_open() {
    data.array.local O
    printf abc >f
    # more calls than there are descriptors (dash has 3 to 9): each must close its own
    i=0
    while [ "$i" -lt 12 ]; do
        fs.file.hash md5 f O || fail "call $i: a descriptor was not closed"
        i=$((i + 1))
    done
}

test_leaves_no_variables_behind() {
    data.array.local O
    printf abc >f
    fs.file.hash md5 f O
    assert_no_vars __ffh_
}

test_perf() {
    data.array.local O
    head -c 100 /dev/urandom >f
    case $TEST_SHELL in
        bash) _budget=50000 ;;       # measured: 17.3 ms (open, two reads: the second finds the end)
        zsh) _budget=10000 ;;        # measured: 2.1 ms (reads with a builtin, no dd | od)
        bash3) _budget=50000 ;;      # measured: 19.0 ms
        dash) _budget=50000 ;;         # measured: 19.1 ms
        ksh) _budget=50000 ;;        # measured: 13 to 19 ms
    esac
    assert_perf "$_budget" 5 'fs.file.hash md5 f O' '100 bytes'
}
