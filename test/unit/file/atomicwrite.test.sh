# import: file.atomicwrite
# import: file.read
# import: file.statfield

test_new_file() {
    file.atomicwrite f 'new
'
    file.read f s
    assert_eq 'new
' "$s"
}

test_mode_is_kept() {
    printf 'old' > f; chmod 640 f
    file.atomicwrite f 'x'
    file.statfield mode f m
    assert_eq 640 "$m"
    assert_eq x "$(cat f)"
}

test_symlink_target_is_replaced() {
    printf 'old' > real; ln -s real link
    file.atomicwrite link 'via link'
    assert_ok "[ -L link ]"
    assert_eq 'via link' "$(cat real)"
}

test_no_temporary_left() {
    file.atomicwrite f x
    file.atomicwrite f y
    assert_eq "" "$(ls -A | grep '^\.f\.')"
}

test_inode_changes() {
    printf 'old' > f
    exec 7< f
    file.atomicwrite f new
    IFS= read -r old_content <&7 || :
    exec 7<&-
    assert_eq old "$old_content"
    assert_eq new "$(cat f)"
}

test_failures() {
    mkdir d
    assert_rc 1 "file.atomicwrite d x"
    assert_rc 1 "file.atomicwrite /nonexistent/dir/f x"
    assert_rc 2 "file.atomicwrite f"
}

test_caller_noclobber_off_is_kept() {
    set +C
    file.atomicwrite f one
    case $- in *C*) set +C; fail "noclobber left on" ;; esac
    assert_eq one "$(cat f)"
}

test_caller_noclobber_on_is_kept() {
    printf 'old' > f
    set -C
    file.atomicwrite f new; _rc=$?
    case $- in *C*) set +C ;; *) fail "noclobber turned off" ;; esac
    assert_eq 0 "$_rc"
    assert_eq new "$(cat f)"
}

# ---- performance ------------------------------------------------------------

# Processes: the subshell for the temporary name, mv, and stat and chmod for an existing file.
test_perf() {
    printf 'x' > f
    assert_perf 50000 10 'file.atomicwrite f "content"'
}
