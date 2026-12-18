# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.md5sum

setup() {
    printf 'abc' > a.txt
    printf '' > empty.txt
    printf 'hello\n' > h.txt
}

test_hash_file_and_stdin() {
    assert_out "900150983cd24fb0d6963f7d28e17f72  a.txt" "cmd.md5sum a.txt"
    assert_out "d41d8cd98f00b204e9800998ecf8427e  empty.txt" "cmd.md5sum empty.txt"
    assert_out "900150983cd24fb0d6963f7d28e17f72  -" "printf abc | cmd.md5sum"
    assert_out "900150983cd24fb0d6963f7d28e17f72  -" "printf abc | cmd.md5sum -"
}

test_modes() {
    assert_out "900150983cd24fb0d6963f7d28e17f72 *a.txt" "cmd.md5sum -b a.txt"
    assert_out "900150983cd24fb0d6963f7d28e17f72  a.txt" "cmd.md5sum -t a.txt"
    assert_out "MD5 (a.txt) = 900150983cd24fb0d6963f7d28e17f72" "cmd.md5sum --tag a.txt"
}

test_several_files() {
    run "cmd.md5sum a.txt empty.txt"
    assert_eq "900150983cd24fb0d6963f7d28e17f72  a.txt
d41d8cd98f00b204e9800998ecf8427e  empty.txt" "$OUTL"
}

test_var() {
    cmd.md5sum --var v a.txt
    assert_eq "900150983cd24fb0d6963f7d28e17f72  a.txt
" "$v"
}

test_check() {
    cmd.md5sum a.txt > sums
    run "cmd.md5sum -c sums"
    assert_eq 0 "$RC"
    assert_contains "$OUT" "a.txt: OK"
    run "cmd.md5sum --status -c sums"
    assert_eq 0 "$RC"
    assert_eq "" "$OUT"
}

# the digest in a check file may be in upper case: it is compared in lower case, without a process
test_check_uppercase_digest() {
    printf '900150983CD24FB0D6963F7D28E17F72  a.txt\n' > up
    run "cmd.md5sum -c up"
    assert_eq 0 "$RC"
    assert_contains "$OUT" "a.txt: OK"
}

test_check_failure() {
    printf '00000000000000000000000000000000  a.txt\n' > bad
    run "cmd.md5sum -c bad"
    assert_eq 1 "$RC"
    assert_contains "$OUT" "a.txt: FAILED"
    run "cmd.md5sum --status -c bad"
    assert_eq 1 "$RC"
}

test_check_missing_ignored() {
    printf '00000000000000000000000000000000  missing\n' > m
    run "cmd.md5sum --ignore-missing -c m"
    assert_eq 0 "$RC"
}

test_bad_option() {
    run "cmd.md5sum --nope a.txt"
    assert_eq 2 "$RC"
}

test_missing_file() {
    run "cmd.md5sum no-such-file"
    assert_eq 1 "$RC"
    assert_contains "$ERR" "No such file or directory"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=150000 _n=5 ;;
        bash3) _budget=50000 _n=10 ;;
        bash) _budget=50000 _n=20 ;;     # measured 28 ms (shasum) and 25 ms (md5sum): the digest of a file reads it
                                        # through io.each, whose last call (finding the end) forks a dd | od
        *) _budget=25000 _n=20 ;;        # zsh: measured 7 ms, its read is a builtin
    esac
    assert_perf "$_budget" "$_n" "cmd.md5sum --var _v a.txt"
}
