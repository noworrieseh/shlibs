# import: cmd.cat

setup() {
    printf 'a\0b\351\nc' >bin
    printf 'one\ntwo\n' >text
    printf 'tail' >nonl
    : >empty
}
test_copies_bytes_exactly() {
    cmd.cat bin >out
    assert_ok "cmp -s bin out" "NUL and high bytes kept"
}
test_several_files_and_stdin() {
    printf 'IN' | cmd.cat text - nonl >out
    printf 'one\ntwo\nINtail' >want
    assert_ok "cmp -s want out"
}
test_no_arguments_reads_stdin() { printf 'x\0y' | cmd.cat >out; printf 'x\0y' >want; assert_ok "cmp -s want out"; }
test_empty_file() { cmd.cat empty >out; assert_ok "cmp -s empty out"; }
test_unreadable_file_does_not_cut_the_next_one_short() {
    cmd.cat missing text >out 2>/dev/null
    assert_eq 1 $? "status"
    assert_ok "cmp -s text out"
}
test_directory_fails() { assert_rc 1 "cmd.cat . 2>/dev/null"; }
test_output_matches_cat() { cmd.cat bin text nonl >out; cat bin text nonl >want; assert_ok "cmp -s want out"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        sh) _budget=10000 _n=20 ;;   # runs cat: one process
        *) _budget=250 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "cmd.cat text >/dev/null"
}
