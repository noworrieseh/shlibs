# import: file.isempty

test_files() {
    : > empty; printf 'x' > full
    assert_ok "file.isempty empty"
    assert_fails "file.isempty full"
}

test_directories() {
    mkdir e d h dd
    : > d/x; : > h/.hidden; : > dd/..odd
    assert_ok "file.isempty e"
    assert_ok "file.isempty e/"
    assert_fails "file.isempty d"
    assert_fails "file.isempty h"
    assert_fails "file.isempty dd"
}

test_missing_and_usage() {
    assert_fails "file.isempty nosuch"
    assert_rc 2 "file.isempty ''"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    mkdir e
    assert_perf 500 500 'file.isempty e'
}
