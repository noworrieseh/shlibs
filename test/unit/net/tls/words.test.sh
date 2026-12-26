# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.open
# import: data.array

# The helpers that session.dash (dash and ksh) uses to keep a TLS record as a list of byte values, never as an
# array: under dash every array element is a variable, and each variable makes every other variable access slower
# (lib/net/tls/DESIGN.md, "Records as lists").  The bash and zsh sessions work on native arrays and have none of them.
_no_words() { skip_on "bash bash3 zsh" "the list helpers are in session.dash, which dash and ksh use"; }

# the bytes on standard input as decimal values on one line
_bytes() { od -An -v -tu1 | tr -s ' \n' '  ' | sed 's/^ *//; s/ *$//'; }

test_putwords_writes_the_bytes() {
    _no_words && return 0
    assert_eq "0 65 255 10 0 128" "$(__net_tls_putwords '0 65 255 10 0 128' | _bytes)"
}
test_putwords_writes_every_byte_value() {
    _no_words && return 0
    _all=; _i=0
    while [ "$_i" -lt 256 ]; do _all="$_all $_i"; _i=$((_i + 1)); done
    assert_eq "${_all# }" "$(__net_tls_putwords "${_all# }" | _bytes)"
}
test_putwords_stops_at_the_limit() {
    _no_words && return 0
    assert_eq "7 8" "$(__net_tls_putwords '7 8 9 10' 2 | _bytes)"
    assert_eq "" "$(__net_tls_putwords '7 8' 0 | _bytes)" "a limit of 0"
    assert_eq "7 8" "$(__net_tls_putwords '7 8' 5 | _bytes)" "a limit past the end"
}
test_putwords_of_nothing_writes_nothing() {
    _no_words && return 0
    assert_eq "" "$(__net_tls_putwords '' | _bytes)"
}

# the record nonce is the IV with the 64-bit sequence number, big-endian, xor-ed into its last 8 bytes
test_nonce_words_xors_the_sequence_number_into_the_last_eight_bytes() {
    _no_words && return 0
    data.array.declare nw_iv 1 2 3 4 5 6 7 8 9 10 11 12
    __net_tls_nonce_words nw_iv 0 nw_n;                   assert_eq "1 2 3 4 5 6 7 8 9 10 11 12" "$nw_n" "sequence 0"
    __net_tls_nonce_words nw_iv 1 nw_n;                   assert_eq "1 2 3 4 5 6 7 8 9 10 11 13" "$nw_n" "sequence 1: the last byte, 12 xor 1"
    __net_tls_nonce_words nw_iv 258 nw_n;                 assert_eq "1 2 3 4 5 6 7 8 9 10 10 14" "$nw_n" "sequence 0x0102: the last two bytes"
    __net_tls_nonce_words nw_iv 4294967296 nw_n;          assert_eq "1 2 3 4 5 6 7 9 9 10 11 12" "$nw_n" "sequence 2^32: byte 7"
    # all eight bytes at once; below 2^53, where ksh93's arithmetic is exact (a real sequence number is far below it)
    __net_tls_nonce_words nw_iv 283686952306183 nw_n;     assert_eq "1 2 3 4 5 7 5 11 13 15 13 11" "$nw_n" "sequence 0x0001020304050607: bytes 4 to 11"
}
test_nonce_words_refuses_something_that_is_not_an_array() {
    _no_words && return 0
    assert_rc 2 '__net_tls_nonce_words nw_nope 0 nw_n' "not an array"
}

# ksh93 writes a record to the descriptor itself, as __net_tls_sendbytes does (see sendbytes.test.sh): a peer that
# has closed must make the write fail with status 1 and leave the shell alone, not end it with SIGPIPE
test_sendwords_to_a_closed_peer_fails_and_the_shell_survives() {
    skip_on "bash bash3 zsh dash" "ksh writes to the descriptor itself (dash writes through a handle, which the proxy and exchange tests cover)" && return 0
    command -v mkfifo >/dev/null 2>&1 || return 0
    mkfifo p
    exec 5<>p 6>p
    exec 5>&-                                   # no reader is left on p: a write to fd 6 raises SIGPIPE
    __net_tls_sendwords 6 "97 98 99"; _rc=$?
    exec 6>&-
    assert_eq 1 "$_rc" "the write fails, and the shell is still here to say so"
}
