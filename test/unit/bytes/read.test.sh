# import: bytes.read
# import: array
. "$TEST_ROOT/test/unit/array/_helpers.sh"

setup() { printf 'a\0b\351\n\0' >bin; : >empty; }
test_reads_every_byte() { bytes.read bin A; assert_eq "97|0|98|233|10|0|" "$(contents A)"; }
test_matches_od() {
    head -c 300 /dev/urandom >rnd
    bytes.read rnd A
    want=$(od -An -v -tu1 rnd | tr -s ' \n' '  ' | sed 's/^ //; s/ $//')
    array.join A ' ' got
    assert_eq "$want" "$got"
}
test_empty_file() { bytes.read empty A; array.length A n; assert_eq 0 "$n"; }
test_missing_file() { assert_rc 1 "bytes.read nope A"; assert_rc 1 "bytes.read . A"; }
test_bad_arguments() { assert_rc 2 "bytes.read bin"; assert_rc 2 "bytes.read bin 'bad name'"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=10000 _n=20 ;;   # od: one process
        *) _budget=500 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "bytes.read bin A"
}
