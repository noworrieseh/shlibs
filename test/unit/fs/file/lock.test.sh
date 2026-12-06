# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.lock
# import: fs.file.unlock

test_lock_and_unlock() {
    fs.file.lock L
    assert_eq 0 $?
    assert_ok "[ -d L ]"
    assert_eq "$$" "$(cat L/pid)"
    fs.file.unlock L
    assert_eq 0 $?
    assert_fails "[ -e L ]"
}

test_held_lock_is_not_taken() {
    mkdir L; printf '%s\n' "$$" > L/pid
    assert_rc 1 "fs.file.lock L"
}

test_waits_up_to_timeout() {
    mkdir L; printf '%s\n' "$$" > L/pid
    ( sleep 0.3; rm -f L/pid; rmdir L ) &
    fs.file.lock L 3
    assert_eq 0 $?
    wait
}

test_stale_lock_is_broken() {
    mkdir L; printf '999999\n' > L/pid
    fs.file.lock L
    assert_eq 0 $?
    assert_eq "$$" "$(cat L/pid)"
}

test_lock_without_pid_is_not_broken() {
    mkdir L
    assert_rc 1 "fs.file.lock L"
}

test_unlock_only_our_own() {
    mkdir L; printf '1\n' > L/pid
    assert_rc 1 "fs.file.unlock L"
    assert_ok "[ -d L ]"
    assert_rc 1 "fs.file.unlock nosuch"
}

test_bad_arguments() {
    assert_rc 2 "fs.file.lock ''"
    assert_rc 2 "fs.file.lock L 1.5"
    assert_rc 2 "fs.file.unlock ''"
}

# ---- performance ------------------------------------------------------------

# mkdir and rmdir are processes.
test_perf() {
    assert_perf 50000 10 'fs.file.lock L; fs.file.unlock L'
}
