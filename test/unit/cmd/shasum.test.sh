# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.shasum

# Reference digests (NIST vectors; "abc" and the empty message) and the lines the real shasum 6.02 prints.
setup() {
    printf 'abc' > a.txt
    printf '' > empty.txt
    printf 'hello' > h.txt
    mkdir dir
    A1=a9993e364706816aba3e25717850c26c9cd0d89d
    A256=ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad
    A384=cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7
    E1=da39a3ee5e6b4b0d3255bfef95601890afd80709
    E256=e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855
    E384=38b060a751ac96384cd9327eb1b1e36a21fdb71114be07434c0cc7bf63f6e1da274edebfe76f65fbd51ad2f14898b95b
    Z=0000000000000000000000000000000000000000
}

test_hash_file_and_stdin() {
    assert_out "$A1  a.txt" "cmd.shasum a.txt"
    assert_out "$A1  -" "printf abc | cmd.shasum"
    assert_out "$A1  -" "printf abc | cmd.shasum -"
    assert_out "$A256  -" "printf abc | cmd.shasum -a 256"
}

test_algorithms() {
    assert_out "$A1  a.txt" "cmd.shasum -a 1 a.txt"
    assert_out "$A256  a.txt" "cmd.shasum -a 256 a.txt"
    assert_out "$A384  a.txt" "cmd.shasum -a 384 a.txt"
    assert_out "$A256  a.txt" "cmd.shasum -a256 a.txt"
    assert_out "$A256  a.txt" "cmd.shasum --algorithm=256 a.txt"
    assert_out "$A256  a.txt" "cmd.shasum -a 1 -a 256 a.txt"
}

test_empty_file() {
    assert_out "$E1  empty.txt" "cmd.shasum empty.txt"
    assert_out "$E256  empty.txt" "cmd.shasum -a 256 empty.txt"
    assert_out "$E384  empty.txt" "cmd.shasum -a 384 empty.txt"
}

test_modes() {
    assert_out "$A1 *a.txt" "cmd.shasum -b a.txt"
    assert_out "$A1  a.txt" "cmd.shasum -t a.txt"
    assert_out "SHA1 (a.txt) = $A1" "cmd.shasum --tag a.txt"
    assert_out "SHA256 (a.txt) = $A256" "cmd.shasum --tag -a 256 a.txt"
    assert_out "SHA384 (a.txt) = $A384" "cmd.shasum --tag -a 384 a.txt"
    run "cmd.shasum -b -t a.txt"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "Ambiguous file mode"
}

test_several_files() {
    run "cmd.shasum a.txt empty.txt"
    assert_eq "$A1  a.txt
$E1  empty.txt" "$OUTL"
}

test_escaped_names() {
    printf abc > 'back\slash.txt'
    assert_out "\\$A1  back\\\\slash.txt" "cmd.shasum 'back\\slash.txt'"
    assert_out "\\SHA1 (back\\\\slash.txt) = $A1" "cmd.shasum --tag 'back\\slash.txt'"
    nlname='n
l'
    printf abc > "$nlname"
    assert_out "\\$A1  n\\nl" 'cmd.shasum "$nlname"'
    cmd.shasum 'back\slash.txt' "$nlname" > esc
    run "cmd.shasum -c esc"
    assert_eq 0 "$RC"
    assert_eq "back\\slash.txt: OK
$nlname: OK" "$OUTL"
}

test_var() {
    cmd.shasum --var v a.txt
    assert_eq "$A1  a.txt
" "$v"
}

test_check() {
    cmd.shasum a.txt h.txt > sums
    run "cmd.shasum -c sums"
    assert_eq 0 "$RC"
    assert_eq "a.txt: OK
h.txt: OK" "$OUTL"
    run "cmd.shasum -q -c sums"
    assert_eq 0 "$RC"
    assert_eq "" "$OUT"
    run "cmd.shasum --status -c sums"
    assert_eq 0 "$RC"
    assert_eq "" "$OUT"
    assert_eq "" "$ERR"
    run "cmd.shasum -c < sums"
    assert_eq 0 "$RC"
    assert_contains "$OUT" "a.txt: OK"
}

# the algorithm is read from each digest: 64 hex digits are SHA-256 without -a, and a --tag line names it
test_check_algorithm_from_digest() {
    printf '%s  a.txt\n%s  a.txt\n%s *a.txt\n' "$A1" "$A256" "$A384" > sums
    run "cmd.shasum -c sums"
    assert_eq 0 "$RC"
    assert_eq "a.txt: OK
a.txt: OK
a.txt: OK" "$OUTL"
    cmd.shasum --tag -a 256 a.txt > tags
    run "cmd.shasum -c tags"
    assert_eq 0 "$RC"
    assert_eq "a.txt: OK" "$OUTL"
    printf 'SHA1 (a.txt) = %s\n' "$A256" > wrongtag
    run "cmd.shasum -c wrongtag"
    assert_eq 1 "$RC"
    assert_contains "$OUT" "a.txt: FAILED"
}

test_check_uppercase_digest() {
    printf 'A9993E364706816ABA3E25717850C26C9CD0D89D  a.txt\n' > up
    run "cmd.shasum -c up"
    assert_eq 0 "$RC"
    assert_contains "$OUT" "a.txt: OK"
}

test_check_failure() {
    printf '%s  a.txt\n' "$Z" > bad
    run "cmd.shasum -c bad"
    assert_eq 1 "$RC"
    assert_contains "$OUT" "a.txt: FAILED"
    assert_contains "$ERR" "WARNING: 1 computed checksum did NOT match"
    run "cmd.shasum --status -c bad"
    assert_eq 1 "$RC"
    assert_eq "" "$OUT"
    assert_eq "" "$ERR"
    run "cmd.shasum -q -c bad"
    assert_eq 1 "$RC"
    assert_contains "$OUT" "a.txt: FAILED"
}

test_check_missing_file() {
    printf '%s  nope\n' "$Z" > m
    run "cmd.shasum -c m"
    assert_eq 1 "$RC"
    assert_contains "$OUT" "nope: FAILED open or read"
    assert_contains "$ERR" "nope: No such file or directory"
    assert_contains "$ERR" "WARNING: 1 listed file could not be read"
    run "cmd.shasum -s -c m"
    assert_eq 1 "$RC"
    assert_eq "" "$OUT"
    assert_contains "$ERR" "nope: No such file or directory"
}

test_check_ignore_missing() {
    printf '%s  nope\n' "$Z" > m
    run "cmd.shasum --ignore-missing -c m"
    assert_eq 1 "$RC"
    assert_eq "" "$OUT"
    assert_contains "$ERR" "m: no file was verified"
    printf '%s  nope\n%s  a.txt\n' "$Z" "$A1" > m2
    run "cmd.shasum --ignore-missing -c m2"
    assert_eq 0 "$RC"
    assert_eq "a.txt: OK" "$OUTL"
}

test_check_bad_lines() {
    printf '%s  a.txt\ngarbage\n' "$A1" > sb
    run "cmd.shasum -c sb"
    assert_eq 0 "$RC"
    assert_eq "a.txt: OK" "$OUTL"
    assert_contains "$ERR" "WARNING: 1 line is improperly formatted"
    assert_eq "" "$(printf '%s' "$ERR" | grep 'sb: 2')"
    run "cmd.shasum -w -c sb"
    assert_eq 0 "$RC"
    assert_contains "$ERR" "sb: 2: improperly formatted SHA checksum line"
    run "cmd.shasum --strict -c sb"
    assert_eq 1 "$RC"
    run "cmd.shasum -s --strict -c sb"
    assert_eq 1 "$RC"
    assert_eq "" "$OUT"
    assert_eq "" "$ERR"
}

# # starts a comment; an empty line is not a checksum line
test_check_comments_and_blank_lines() {
    printf '# comment\n%s  a.txt\n\n' "$A1" > c
    run "cmd.shasum -w -c c"
    assert_eq 0 "$RC"
    assert_contains "$ERR" "c: 3: improperly formatted SHA checksum line"
    assert_contains "$ERR" "WARNING: 1 line is improperly formatted"
    printf '%s  a.txt' "$A1" > nonl
    run "cmd.shasum -c nonl"
    assert_eq 0 "$RC"
    assert_eq "a.txt: OK" "$OUTL"
}

# a check file with no checksum line at all: one message, no WARNING line
test_check_no_valid_lines() {
    printf 'garbage\n' > g
    run "cmd.shasum -c g"
    assert_eq 1 "$RC"
    assert_eq "" "$OUT"
    assert_contains "$ERR" "g: no properly formatted SHA checksum lines found"
    assert_eq "" "$(printf '%s' "$ERR" | grep WARNING)"
    : > e
    run "cmd.shasum -c e"
    assert_eq 1 "$RC"
    assert_contains "$ERR" "e: no properly formatted SHA checksum lines found"
    run "cmd.shasum -c < g"
    assert_eq 1 "$RC"
    assert_contains "$ERR" "standard input: no properly formatted"
}

test_check_unreadable_check_file() {
    run "cmd.shasum -c nofile"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "nofile: No such file or directory"
}

test_unsupported() {
    for _a in 224 512 512224 512256; do
        run "cmd.shasum -a $_a a.txt"
        assert_eq 2 "$RC"
        assert_contains "$ERR" "cmd.shasum: not supported: -a $_a"
        assert_eq "" "$OUT"
    done
    run "cmd.shasum -U a.txt"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "not supported"
    run "cmd.shasum -0 a.txt"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "not supported"
    # a check line it cannot verify (128 hex digits is SHA-512)
    printf '%s  a.txt\n' "$(printf '%128s' '' | tr ' ' 0)" > s512
    run "cmd.shasum -c s512"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "not supported: -a 512"
}

test_bad_algorithm_and_option() {
    run "cmd.shasum -a 999 a.txt"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "Unrecognized algorithm"
    run "cmd.shasum --nope a.txt"
    assert_eq 2 "$RC"
}

test_missing_file_and_directory() {
    run "cmd.shasum no-such-file a.txt"
    assert_eq 1 "$RC"
    assert_contains "$ERR" "no-such-file: No such file or directory"
    assert_eq "$A1  a.txt" "$OUTL"
    run "cmd.shasum dir"
    assert_eq 1 "$RC"
    assert_contains "$ERR" "dir: Is a directory"
}

test_help_and_version() {
    run "cmd.shasum --help"
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Usage: cmd.shasum"
    run "cmd.shasum -v"
    assert_eq 0 "$RC"
    assert_contains "$OUT" "cmd.shasum"
}

test_no_state_between_calls() {
    cmd.shasum --var _o a.txt
    cmd.shasum -c sums >/dev/null 2>&1
    assert_no_vars __cmd_shasum_args
    assert_no_vars __csh_
    assert_no_vars __css_
    assert_no_vars __csc_
}

# the file is hashed 8 KB at a time: sizes around block (64, 128) and chunk (8192) boundaries
test_matches_shasum_binary() {
    command -v shasum >/dev/null 2>&1 || return 0
    for _n in 0 1 55 56 63 64 65 111 112 119 120 127 128 129 8191 8192 8193; do
        head -c "$_n" /dev/zero | tr '\000' x > f
        _want=$(command shasum f)
        assert_eq "$_want" "$(cmd.shasum f)" "sha1, $_n bytes"
        case $_n in
            0|55|56|63|64|111|112|127|128|8193)
                _want=$(command shasum -a 256 f)
                assert_eq "$_want" "$(cmd.shasum -a 256 f)" "sha256, $_n bytes"
                _want=$(command shasum -a 384 f)
                assert_eq "$_want" "$(cmd.shasum -a 384 f)" "sha384, $_n bytes"
                ;;
        esac
    done
    _want=$(head -c 300 /dev/zero | tr '\000' y | command shasum -a 256)
    assert_eq "$_want" "$(head -c 300 /dev/zero | tr '\000' y | cmd.shasum -a 256)" "stdin"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=150000 _n=5 ;;
        bash3) _budget=50000 _n=10 ;;
        bash) _budget=50000 _n=20 ;;     # measured 28 ms (shasum) and 25 ms (md5sum): the digest of a file reads it
                                        # through io.each, whose last call (finding the end) forks a dd | od
        *) _budget=25000 _n=20 ;;        # zsh: measured 7 ms, its read is a builtin
    esac
    assert_perf "$_budget" "$_n" "cmd.shasum --var _v a.txt"
}
