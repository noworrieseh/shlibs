# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: io.each
# import: io.fd
# import: fs.stream
# import: data.array

# count TOTALVAR CHUNK: add the chunk's length to the variable TOTALVAR (a plain function callback)
count() {
    data.array.length "$2" __cn
    eval "$1=\$(( $1 + __cn ))"
    calls=$((calls + 1))
}
# stop_after LIMITVAR CHUNK: fail once LIMITVAR calls have been made
stop_after() { calls=$((calls + 1)); [ "$calls" -lt "$1" ]; }
failing_reader() { return 3; }
usage_reader() { return 2; }

test_fs_stream_whole_file() {
    head -c 20000 /dev/urandom >in
    fs.stream.open h in
    total=0 calls=0
    io.each fs.stream.read h 8192 count total; assert_eq 0 $? "a clean end"
    fs.stream.close h
    assert_eq 20000 "$total" "every byte, once"
    assert_eq 3 "$calls" "8192, 8192 and 3616"
}
test_fd_reader_and_dotted_callback() {
    data.array.local ACC
    printf 'abcdefghij' >in
    io.fd.open fd r in
    io.each io.fd.read "$fd" 3 data.array.concat ACC; assert_eq 0 $?
    io.fd.close "$fd"
    data.array.join ACC , j
    assert_eq "97,98,99,100,101,102,103,104,105,106" "$j" "a dotted public name as the callback, chunks in order"
}
test_empty_source() {
    : >in; fs.stream.open h in
    total=0 calls=0
    io.each fs.stream.read h 8192 count total; assert_eq 0 $?
    fs.stream.close h
    assert_eq 0 "$calls" "no chunk, no call"
}
test_reader_fails() {
    total=0 calls=0
    io.each failing_reader x 10 count total; assert_eq 3 $?
    io.each usage_reader x 10 count total; assert_eq 2 $? "a reader's usage error"
    assert_eq 0 "$calls"
}
test_callback_stops() {
    head -c 1000 /dev/zero >in
    io.fd.open fd r in
    calls=0
    io.each io.fd.read "$fd" 100 stop_after 3; assert_eq 4 $? "the callback said stop"
    io.fd.close "$fd"
    assert_eq 3 "$calls" "and nothing was read after it"
}
# The caller's variables may have any name, those io.each uses for itself included.
test_caller_names() {
    printf 'abcde' >in
    io.fd.open fd r in
    chunk=0 calls=0
    io.each io.fd.read "$fd" 2 count chunk; assert_eq 0 $?
    io.fd.close "$fd"
    assert_eq 5 "$chunk" "a total kept in a variable called chunk"
}
test_bad() {
    assert_rc 2 'io.each io.fd.read 0 10'
    assert_rc 2 'io.each io.fd.read 0 x count t'
    assert_rc 2 "io.each 'bad reader' 0 10 count t"
    assert_rc 2 'io.each io.fd.read 0 10 1bad t'
}

test_perf() {
    head -c 100 /dev/urandom >in
    total=0 calls=0
    case $TEST_SHELL in dash|ksh) _budget=25000 ;; *) _budget=5000 ;; esac   # dash, ksh: a dd and od per read
    assert_perf "$_budget" 10 'io.fd.open fd r in; io.each io.fd.read "$fd" 64 count total; io.fd.close "$fd"' '100 bytes in two chunks'
}
