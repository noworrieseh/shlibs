# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.sha1
# import: data.bytes.tohex
# import: data.array

# want FILE: the digest of FILE by an independent tool, in WANT (empty when there is none)
want() {
    WANT=
    if command -v shasum >/dev/null 2>&1; then WANT=$(shasum -a 1 "$1"); WANT=${WANT%% *}
    elif command -v sha1sum >/dev/null 2>&1; then WANT=$(sha1sum "$1"); WANT=${WANT%% *}
    else WANT=$(python3 -c 'import hashlib,sys; print(hashlib.sha1(open(sys.argv[1],"rb").read()).hexdigest())' "$1" 2>/dev/null)
    fi
}

# Sizes around the 8 KB pieces and the 64-byte blocks, NULs and high bytes included.
test_sizes() {
    data.array.local O
    case $TEST_SHELL in dash|ksh) _sizes='0 1 64 8192 8193' ;; *) _sizes='0 1 55 56 64 8191 8192 8193 20000' ;; esac
    for n in $_sizes; do
        head -c "$n" /dev/urandom >f
        want f; [ -n "$WANT" ] || { skip_on "$TEST_SHELL" 'no shasum, sha1sum or python3 to compare with'; return 0; }
        fs.file.sha1 f O; assert_eq 0 $? "$n"
        assert_eq "$WANT" "$(data.bytes.tohex O)" "$n bytes"
    done
}
test_not_a_file() {
    data.array.local O
    data.array.fill O 1 2 3
    assert_rc 1 'fs.file.sha1 nofile O'
    mkdir d; assert_rc 1 'fs.file.sha1 d O' "a directory"
    data.array.length O n; assert_eq 3 "$n" "OUTARRAY left alone"
}
test_bad() {
    : >f
    assert_rc 2 'fs.file.sha1 f notarray'
    assert_rc 2 "fs.file.sha1 f 'bad name'"
    assert_rc 2 'fs.file.sha1 f'
}
test_replaces_output() {
    data.array.local O
    printf abc >f
    data.array.fill O 1 2 3
    fs.file.sha1 f O
    assert_eq a9993e364706816aba3e25717850c26c9cd0d89d "$(data.bytes.tohex O)"
    data.array.length O n; assert_eq 20 "$n"
}

test_stdin() {
    data.array.local O
    assert_out a9993e364706816aba3e25717850c26c9cd0d89d "printf abc | (fs.file.sha1 - O; data.bytes.tohex O)"
}

test_perf() {
    data.array.local O
    head -c 100 /dev/urandom >f
    case $TEST_SHELL in
        bash) _budget=50000 ;;       # measured: 19.6 ms (open, two reads: the second finds the end)
        zsh) _budget=10000 ;;        # measured: 2.3 ms (reads with a builtin, no dd | od)
        bash3) _budget=50000 ;;      # measured: 20.4 ms
        dash) _budget=50000 ;;         # measured: 21.2 ms
        ksh) _budget=50000 ;;        # measured: 13 to 19 ms
    esac
    assert_perf "$_budget" 5 'fs.file.sha1 f O' '100 bytes'
}
