# import: fs.file.sha256
# import: data.bytes.tohex
# import: data.array

# want FILE: the digest of FILE by an independent tool, in WANT (empty when there is none)
want() {
    WANT=
    if command -v shasum >/dev/null 2>&1; then WANT=$(shasum -a 256 "$1"); WANT=${WANT%% *}
    elif command -v sha256sum >/dev/null 2>&1; then WANT=$(sha256sum "$1"); WANT=${WANT%% *}
    else WANT=$(python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$1" 2>/dev/null)
    fi
}

# Sizes around the 8 KB pieces and the 64-byte blocks, NULs and high bytes included.
test_sizes() {
    data.array.local O
    case $TEST_SHELL in sh) _sizes='0 1 64 8192 8193' ;; *) _sizes='0 1 55 64 8191 8192 8193 20000' ;; esac
    for n in $_sizes; do
        head -c "$n" /dev/urandom >f
        want f; [ -n "$WANT" ] || { skip_on "$TEST_SHELL" 'no shasum, sha256sum or python3 to compare with'; return 0; }
        fs.file.sha256 f O; assert_eq 0 $? "$n"
        assert_eq "$WANT" "$(data.bytes.tohex O)" "$n bytes"
    done
}
test_not_a_file() {
    data.array.local O
    data.array.fill O 1 2 3
    assert_rc 1 'fs.file.sha256 nofile O'
    mkdir d; assert_rc 1 'fs.file.sha256 d O' "a directory"
    data.array.length O n; assert_eq 3 "$n" "OUTARRAY left alone"
}
test_bad() {
    : >f
    assert_rc 2 'fs.file.sha256 f notarray'
    assert_rc 2 "fs.file.sha256 f 'bad name'"
    assert_rc 2 'fs.file.sha256 f'
}

test_perf() {
    data.array.local O
    head -c 100 /dev/urandom >f
    case $TEST_SHELL in
        bash) _budget=25000 ;;       # open, one read (dd | od), two blocks
        zsh) _budget=25000 ;;
        bash3) _budget=50000 ;;
        sh) _budget=50000 ;;
    esac
    assert_perf "$_budget" 5 'fs.file.sha256 f O' '100 bytes'
}
