# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.stream.open
# import: fs.path.realpath

# The handle holds the physical path, and the scratch directory may be reached through a symlink
# (/tmp is one on macOS), so the expected path is made with fs.path.realpath too.

test_handle_holds_position_size_and_physical_path() {
    printf 'hello' >f
    fs.stream.open h f; assert_eq 0 $?
    fs.path.realpath f rp
    assert_eq "0 5 $rp" "$h"
}

test_other_forms_of_the_path() {
    printf 'abc' >f; mkdir d
    fs.path.realpath f rf
    fs.stream.open h ./d/../f; assert_eq "0 3 $rf" "$h"
    ln -s f link
    fs.stream.open h link; assert_eq 0 $?
    assert_eq "0 3 $rf" "$h" "a symlink is followed, and its target's size is used"
    printf 'x' >'a b'
    fs.path.realpath 'a b' rp
    fs.stream.open h 'a b'; assert_eq "0 1 $rp" "$h"
    printf 'xy' >-dash
    fs.path.realpath -dash rp
    fs.stream.open h -dash; assert_eq 0 $?
    assert_eq "0 2 $rp" "$h"
}

test_empty_file() {
    : >e
    fs.stream.open h e; assert_eq 0 $?
    fs.path.realpath e rp
    assert_eq "0 0 $rp" "$h"
}

test_failures_empty_the_handle() {
    h=old
    assert_rc 1 'fs.stream.open h nosuch'; assert_eq "" "$h"
    mkdir d
    h=old; assert_rc 1 'fs.stream.open h d'; assert_eq "" "$h" "a directory"
    h=old; assert_rc 1 "fs.stream.open h ''"; assert_eq "" "$h" "an empty name"
    ln -s nosuch dangling
    h=old; assert_rc 1 'fs.stream.open h dangling'; assert_eq "" "$h" "a dangling symlink"
    if mkfifo p 2>/dev/null; then
        h=old; assert_rc 1 'fs.stream.open h p'; assert_eq "" "$h" "a FIFO"
    fi
}

test_unreadable_file() {
    [ "$(id -u)" = 0 ] && return 0   # root can read it anyway
    : >u; chmod 000 u
    h=old; assert_rc 1 'fs.stream.open h u'; assert_eq "" "$h"
    chmod 600 u
}

test_bad_arguments() {
    : >f
    assert_rc 2 "fs.stream.open 'bad name' f"
    assert_rc 2 'fs.stream.open h'
    assert_rc 2 'fs.stream.open h f extra'
    assert_rc 2 'fs.stream.open'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf 'hello' >f
    case $TEST_SHELL in
        zsh) _budget=1000 ;;     # zstat: no process
        dash|bash3) _budget=15000 ;;
        *) _budget=10000 ;;      # one stat process
    esac
    assert_perf "$_budget" 20 'fs.stream.open h f'
}
