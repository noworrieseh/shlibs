# import: path.isunder

test_inside() {
    assert_ok "path.isunder /a/b /a"
    assert_ok "path.isunder /a/b/c/ /a/b"
    assert_ok "path.isunder /a /a"
    assert_ok "path.isunder /anything /"
    assert_ok "path.isunder /a/x/../b /a"
}

test_outside() {
    assert_fails "path.isunder /ab /a"
    assert_fails "path.isunder /a/b/../../etc /a"
    assert_fails "path.isunder /a /a/b"
    assert_fails "path.isunder '' /a"
    assert_fails "path.isunder /a ''"
}

test_relative_paths_use_the_working_directory() {
    assert_ok "path.isunder sub/f '$TEST_DIR'"
    assert_fails "path.isunder ../f '$TEST_DIR'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 1000 500 'path.isunder /usr/local/lib /usr/local'
}
