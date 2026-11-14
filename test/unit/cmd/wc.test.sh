# import: cmd.wc

setup() {
    printf 'a\0b\351\nc d\n  e\t f\r\n' >bin
    printf 'one two\nthree\n' >text
    printf 'no newline' >nonl
    printf 'x\0y \0 z' >nulword
    : >empty
}
same_as_wc() {
    # same_as_wc MODE FILE
    want=$(LC_ALL=C wc -"$1" <"$2"); want=${want##* }
    cmd.wc -"$1" -v got "$2"
    assert_eq "$want" "$got" "-$1 $2"
}
test_counts_match_wc() {
    for f in bin text nonl nulword empty; do
        for m in c l w; do same_as_wc $m $f; done
    done
}
test_known_counts() {
    cmd.wc -c -v n bin; assert_eq 17 "$n"
    cmd.wc -l -v n nonl; assert_eq 0 "$n" "a last line without a newline is not counted"
    cmd.wc -w -v n nulword; assert_eq 3 "$n" "a NUL is part of a word"
}
test_stdin() { printf 'a b\nc\n' | { cmd.wc -w -v n; echo "$n"; } >out; assert_eq 3 "$(cat out)"; run "printf 'x\n' | cmd.wc -l -"; assert_eq 1 "$OUTL"; }
test_prints_only_the_number() { run "cmd.wc -l text"; assert_eq 2 "$OUTL"; }
test_glob_characters_are_words_not_patterns() { printf '* ?\n' >g; : >other; cmd.wc -w -v n g; assert_eq 2 "$n"; }
test_missing_file() { assert_rc 1 "cmd.wc -l missing"; assert_rc 1 "cmd.wc -l ."; }
test_options() {
    assert_rc 2 "cmd.wc text"
    assert_rc 2 "cmd.wc -c -l text"
    assert_rc 2 "cmd.wc -x text"
    assert_rc 2 "cmd.wc -l -v 'bad name' text"
    assert_rc 2 "cmd.wc -l text text"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=10000 _n=20 ;;   # runs wc: one process
        *) _budget=250 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "cmd.wc -l -v n text"
}
