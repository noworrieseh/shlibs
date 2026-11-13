# import: file
. "$TEST_ROOT/test/unit/file/_fixtures.sh"

setup() { make_fixtures; }

# refstat FILE BSD_FORMAT GNU_FORMAT
refstat() { stat -f "$2" "$1" 2>/dev/null || stat -c "$3" "$1"; }

test_size()  { assert_eq "$(refstat nl.txt %z %s)" "$(file.stat -f size nl.txt)"; }
test_mtime() { assert_eq "$(refstat nl.txt %m %Y)" "$(file.stat -f mtime nl.txt)"; }
test_uid()   { assert_eq "$(refstat nl.txt %u %u)" "$(file.stat -f uid nl.txt)"; }
test_gid()   { assert_eq "$(refstat nl.txt %g %g)" "$(file.stat -f gid nl.txt)"; }
test_nlink() { assert_eq "$(refstat nl.txt %l %h)" "$(file.stat -f nlink nl.txt)"; }

test_mode() {
    for m in 644 755 600 400; do
        chmod $m nl.txt
        assert_eq "$m" "$(file.stat -f mode nl.txt)" "mode $m"
    done
}

test_missing_file_fails() {
    assert_rc 1 'file.stat -f size nosuch.txt'
}
