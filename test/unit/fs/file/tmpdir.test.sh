# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.tmpdir

test_made_once_private() {
    TMPDIR=$TEST_DIR
    fs.file.tmpdir my-lib d; assert_eq 0 $?
    assert_ok "[ -d '$d' ]"
    case $d in "$TEST_DIR"/my-lib.??????????) ;; *) fail "name: $d" ;; esac
    assert_eq drwx------ "$(ls -ld "$d" | cut -c1-10)"
    fs.file.tmpdir my-lib d2; assert_eq "$d" "$d2" "the same directory"
    fs.file.tmpdir other.lib d3; assert_ne "$d" "$d3" "another name, another directory"
}
test_made_again_when_gone() {
    TMPDIR=$TEST_DIR
    fs.file.tmpdir again d
    rmdir "$d"
    fs.file.tmpdir again d2; assert_ok "[ -d '$d2' ]"
}
test_bad() {
    assert_rc 2 'fs.file.tmpdir'
    assert_rc 2 "fs.file.tmpdir 'a b' d"
    assert_rc 2 'fs.file.tmpdir a/b d'
    assert_rc 2 "fs.file.tmpdir a 'bad name'"
}

test_perf() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir perf d
    assert_perf 300 100 'fs.file.tmpdir perf d' 'made already'
}
