# import: file.setmtime
# import: file.mtime

test_set() {
    : >f
    file.setmtime f 784111777; assert_eq 0 $?
    file.mtime f v; assert_eq 784111777 "$v"
    file.setmtime f 1709251199; file.mtime f v; assert_eq 1709251199 "$v"
}
test_errors() {
    assert_rc 1 "file.setmtime missing 0"
    : >f; assert_rc 2 "file.setmtime f x"; assert_rc 2 "file.setmtime f"
}

# ---- performance ------------------------------------------------------------

test_perf() { : >f; assert_perf 10000 20 'file.setmtime f 784111777'; }   # one touch process
