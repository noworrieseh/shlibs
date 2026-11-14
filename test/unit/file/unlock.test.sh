# import: file.lock
# import: file.unlock

test_removes_own_lock() {
    file.lock L
    file.unlock L
    assert_fails "[ -e L ]"
}

test_leaves_another_processes_lock() {
    mkdir L; printf '1\n' > L/pid
    assert_rc 1 "file.unlock L"
    assert_file L/pid
}

test_bad_arguments() {
    assert_rc 2 "file.unlock ''"
    assert_rc 1 "file.unlock nosuch"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50000 10 'file.lock L; file.unlock L'
}
