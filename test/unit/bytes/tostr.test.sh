# import: bytes.tostr
# import: bytes.fromstr
# import: array

test_string() { array.declare A 72 105 10; bytes.tostr A v; assert_eq "Hi
" "$v"; }
test_round_trip() { s="$(printf 'a\001\377%%\\b*')"; bytes.fromstr "$s" A; bytes.tostr A v; assert_eq "$s" "$v"; }
test_nul_is_status_1() { array.declare A 65 0 66; assert_rc 1 "bytes.tostr A v"; }
test_empty() { array.declare A; bytes.tostr A v; assert_eq '' "$v"; }
test_bad_arguments() { array.declare B x; assert_rc 2 "bytes.tostr B"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare A 104 101 108 108 111
    case $TEST_SHELL in
        sh) _budget=2500 ;;   # the shell-code shlibs.printf
        *) _budget=1000 ;;   # about 250 us
    esac
    assert_perf "$_budget" 200 "bytes.tostr A v"
}
