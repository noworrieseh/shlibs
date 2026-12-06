# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.touch
# import: fs.file.mtime

test_create() {
    assert_no_file f
    assert_ok 'fs.file.touch f'
    assert_file f
    assert_eq 0 "$(wc -c < f | tr -d ' ')"
}

test_create_without_touch() {
    assert_no_file f
    run 'PATH=/nonexistent fs.file.touch f'
    assert_eq 0 "$RC"
    assert_eq '' "$ERR"
    assert_file f
}

test_multiple() {
    mkdir d
    assert_ok 'fs.file.touch a b d/c'
    assert_file a
    assert_file b
    assert_file d/c
    assert_ok 'fs.file.touch a b d/c'
}

test_existing_updates_time() {
    printf old > f
    touch -t 202001020304.05 f
    fs.file.mtime f before
    assert_ok 'fs.file.touch f'
    fs.file.mtime f after
    assert_ne "$before" "$after"
    assert_eq old "$(cat f)"
}

test_directory_and_symlink() {
    mkdir d
    touch -t 202001020304.05 d
    fs.file.mtime d before
    assert_ok 'fs.file.touch d'
    fs.file.mtime d after
    assert_ne "$before" "$after"
    ln -s target link
    assert_ok 'fs.file.touch link'
    assert_file target
}

test_failures() {
    assert_rc 2 'fs.file.touch'
    assert_rc 2 "fs.file.touch ''"
    run 'fs.file.touch /nonexistent/dir/f'
    assert_eq 1 "$RC"
    assert_eq '' "$ERR"
    run 'fs.file.touch newdir/'
    assert_eq 1 "$RC"
    assert_eq '' "$ERR"
    assert_rc 1 'fs.file.touch good /nonexistent/dir/f'
    assert_file good
    : > existing
    run 'PATH=/nonexistent fs.file.touch existing'
    assert_eq 1 "$RC"
    assert_eq '' "$ERR"
    assert_no_vars __ft_
}

test_perf() {
    : > f
    assert_perf 25000 10 'fs.file.touch f'
}
