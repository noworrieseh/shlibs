# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: io.fd

test_read_and_write() {
    printf 'one\ntwo\n' >f
    io.fd.open fd r f; assert_eq 0 $?
    IFS= read -r l <&"$fd"; assert_eq one "$l"
    io.fd.close "$fd"
    : >w
    io.fd.open fd w w; assert_eq 0 $?
    printf 'x' >&"$fd"; io.fd.close "$fd"
    assert_eq x "$(cat w)"
}
test_two_at_once() {
    printf 'a\n' >a; printf 'b\n' >b
    io.fd.open x r a; io.fd.open y r b
    assert_ne "$x" "$y" "two descriptors"
    IFS= read -r l <&"$y"; assert_eq b "$l"
    io.fd.close "$x"; io.fd.close "$y"
}
test_failures() {
    assert_rc 1 'io.fd.open fd r nofile'
    assert_rc 1 'io.fd.open fd w nofile' "writing needs an existing file"
    : >f
    assert_rc 2 'io.fd.open fd x f'
    assert_rc 2 "io.fd.open 'bad name' r f"
    assert_rc 2 'io.fd.open fd r'
}

test_a_directory_is_not_opened_for_reading() {
    mkdir d
    assert_rc 1 'io.fd.open fd r d' "open(2) allows it, but no read of it works"
    assert_rc 1 'io.fd.open fd rw d'
}

# rw: a file is read and written on one descriptor, and is neither created nor truncated
test_rw_on_a_file() {
    printf 'abc\n' >f
    io.fd.open fd rw f; assert_eq 0 $?
    IFS= read -r l <&"$fd"; assert_eq abc "$l" "read: not truncated"
    printf 'x\n' >&"$fd"
    io.fd.close "$fd"
    assert_eq "abc${__t_nl}x" "$(cat f)" "written after what was read"
    assert_rc 1 'io.fd.open fd rw nofile' "not created"
    assert_rc 2 'io.fd.open fd rw -'
}

# rw on a FIFO opens at once, with no other end: the descriptor is a reader and a writer of its own.
# This is what makes it safe to hold one end with no process on the other (net.tcp.write's test, the
# PREFIX.ack of ext.proc.supervise): r or w here would wait for good.
test_rw_on_a_fifo_never_waits() {
    command -v mkfifo >/dev/null 2>&1 && mkfifo p || { skip_on "$TEST_SHELL" 'mkfifo is needed'; return 0; }
    io.fd.open fd rw p; assert_eq 0 $? "opened with no other end"
    printf 'line\n' >&"$fd"
    IFS= read -r l <&"$fd"; assert_eq line "$l" "what it wrote, back"
    # with it held, a w open of the FIFO has a reader and returns at once too
    io.fd.open w w p; assert_eq 0 $?
    printf 'two\n' >&"$w"; io.fd.close "$w"
    IFS= read -r l <&"$fd"; assert_eq two "$l"
    io.fd.close "$fd"
}
test_dash_is_standard_input_and_output() {
    assert_out 'fd=0 l=one' 'printf "one\ntwo\n" | (io.fd.open fd r -; IFS= read -r l <&"$fd"; printf "fd=%s l=%s" "$fd" "$l")'
    assert_out 'fd=1 x' '(io.fd.open fd w -; printf "fd=%s x" "$fd" >&"$fd")'
}
test_dash_when_standard_input_or_output_is_closed() {
    assert_rc 1 'io.fd.open fd r - <&-'
    assert_rc 1 'io.fd.open fd w - >&-'
}
test_a_file_named_dash_is_opened_as_dot_slash_dash() {
    printf 'z\n' >./-
    io.fd.open fd r ./-; assert_eq 0 $?
    IFS= read -r l <&"$fd"; assert_eq z "$l"
    io.fd.close "$fd"
}

test_perf() {
    : >f
    case $TEST_SHELL in dash) _budget=5000 ;; bash3) _budget=2000 ;; *) _budget=200 ;; esac   # sh: a subshell a probe
    assert_perf "$_budget" 50 'io.fd.open fd r f; io.fd.close "$fd"' 'open and close'
}
