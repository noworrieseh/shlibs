# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.atomicwrite
# import: fs.file.read
# import: fs.file.statfield

test_new_file() {
    fs.file.atomicwrite f 'new
'
    fs.file.read f s
    assert_eq 'new
' "$s"
}

test_mode_is_kept() {
    printf 'old' > f; chmod 640 f
    fs.file.atomicwrite f 'x'
    fs.file.statfield mode f m
    assert_eq 640 "$m"
    assert_eq x "$(cat f)"
}

test_symlink_target_is_replaced() {
    printf 'old' > real; ln -s real link
    fs.file.atomicwrite link 'via link'
    assert_ok "[ -L link ]"
    assert_eq 'via link' "$(cat real)"
}

test_no_temporary_left() {
    fs.file.atomicwrite f x
    fs.file.atomicwrite f y
    assert_eq "" "$(ls -A | grep '^\.f\.')"
}

test_inode_changes() {
    printf 'old' > f
    exec 7< f
    fs.file.atomicwrite f new
    IFS= read -r old_content <&7 || :
    exec 7<&-
    assert_eq old "$old_content"
    assert_eq new "$(cat f)"
}

test_failures() {
    mkdir d
    assert_rc 1 "fs.file.atomicwrite d x"
    assert_rc 1 "fs.file.atomicwrite /nonexistent/dir/f x"
    assert_rc 2 "fs.file.atomicwrite f"
}

test_caller_noclobber_off_is_kept() {
    set +C
    fs.file.atomicwrite f one
    case $- in *C*) set +C; fail "noclobber left on" ;; esac
    assert_eq one "$(cat f)"
}

test_caller_noclobber_on_is_kept() {
    printf 'old' > f
    set -C
    fs.file.atomicwrite f new; _rc=$?
    case $- in *C*) set +C ;; *) fail "noclobber turned off" ;; esac
    assert_eq 0 "$_rc"
    assert_eq new "$(cat f)"
}

# ---- performance ------------------------------------------------------------

# Processes: the subshell for the temporary name, mv, and stat and chmod for an existing file.
test_perf() {
    printf 'x' > f
    assert_perf 50000 10 'fs.file.atomicwrite f "content"'
}
