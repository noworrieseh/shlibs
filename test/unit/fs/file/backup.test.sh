# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.backup

test_backup_copy() {
    printf 'data\n' > f; chmod 640 f
    fs.file.backup f b
    case $b in f.[0-9]*-[0-9]*.bak) ;; *) fail "name [$b]" ;; esac
    assert_eq data "$(cat "$b")"
    assert_eq "$(ls -l f | cut -c1-10)" "$(ls -l "$b" | cut -c1-10)"
}

test_second_backup_gets_a_new_name() {
    printf 'x' > f
    fs.file.backup f b1
    fs.file.backup f b2
    assert_ne "$b1" "$b2"
    assert_file "$b2"
}

test_prints_without_outvar() {
    printf 'x' > f
    run 'fs.file.backup f'
    assert_file "$OUTL"
}

test_failures() {
    mkdir d
    assert_rc 1 "fs.file.backup nosuch"
    assert_rc 1 "fs.file.backup d"
    : > f
    assert_rc 2 "fs.file.backup f 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf 'x' > f
    assert_perf 100000 10 'fs.file.backup f b'
}
