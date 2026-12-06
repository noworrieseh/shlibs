# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.lock
# import: fs.file.unlock

test_removes_own_lock() {
    fs.file.lock L
    fs.file.unlock L
    assert_fails "[ -e L ]"
}

test_leaves_another_processes_lock() {
    mkdir L; printf '1\n' > L/pid
    assert_rc 1 "fs.file.unlock L"
    assert_file L/pid
}

test_bad_arguments() {
    assert_rc 2 "fs.file.unlock ''"
    assert_rc 1 "fs.file.unlock nosuch"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50000 10 'fs.file.lock L; fs.file.unlock L'
}
