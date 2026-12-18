# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.cat

setup() {
    printf 'a\0b\351\nc' >bin
    printf 'one\ntwo\n' >text
    printf 'tail' >nonl
    printf 'a\n\n\n\nb\n\nc\n' >blank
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
test_options_match_cat() {
    for o in -n -b -s -ns -bs -u; do
        cat $o blank text nonl >want
        cmd.cat $o blank text nonl >out
        assert_ok "cmp -s want out" "cat $o"
    done
}
test_var() {
    cmd.cat --var v text nonl
    assert_eq "$(printf 'one\ntwo\ntailX')" "${v}X"
    cmd.cat --var=v text
    assert_eq "$(printf 'one\ntwo\nX')" "${v}X"
}
test_unsupported_option() {
    run "cmd.cat -v text"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "not supported"
    assert_rc 2 "cmd.cat --var 'bad name' text"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=25000 _n=20 ;;   # POSIX sh cannot keep NUL bytes: runs cat
        ksh) _budget=10000 _n=200 ;; # nor can ksh93: runs cat, about 2 ms
        *) _budget=1000 _n=200 ;;
    esac
    assert_perf "$_budget" "$_n" "cmd.cat text >/dev/null"
}
