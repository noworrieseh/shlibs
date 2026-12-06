# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.head
. "$TEST_ROOT/test/unit/cmd/_file_fixtures.sh"

setup() { make_fixtures; }

test_default_matches_head() {
    for f in nl.txt nonl.txt empty.txt "'sp ace.txt'"; do
        same_out "head $f" "cmd.head $f"
    done
}

test_counts_match_head() {
    for f in nl.txt nonl.txt "'sp ace.txt'"; do
        for o in '-n 3' -n3 -3 '-n 100' '-n 0' '-c 5' -c5 '-c 100'; do
            same_out "head $o $f" "cmd.head $o $f"
        done
    done
}

test_several_files_have_headers() {
    same_out "head -n 2 nl.txt nonl.txt" "cmd.head -n 2 nl.txt nonl.txt"
    assert_eq "$(printf '1\none')" "$(cmd.head -q -n 1 nl.txt nonl.txt)"
    assert_eq "$(printf '==> nl.txt <==\n1')" "$(cmd.head -v -n 1 nl.txt)"
}

test_var() {
    cmd.head --var hv -n 2 nl.txt
    assert_eq "$(printf '1\n2\nX')" "${hv}X"
}

test_stdin() {
    same_out "head -n 2 < nl.txt" "cmd.head -n 2 < nl.txt"
}

test_errors() {
    assert_rc 1 'cmd.head nosuch.txt 2>/dev/null'
    assert_rc 2 'cmd.head -n -2 nl.txt 2>/dev/null'
    assert_rc 2 'cmd.head --lines=2 nl.txt 2>/dev/null'
    assert_rc 2 'cmd.head -n 2>/dev/null'
}

# -c counts bytes in a UTF-8 locale too (zsh counts characters in ${#s} and s[i,j] unless told not to)
test_bytes_of_utf8_text() {
    printf 'h\303\251\342\202\254llo\n' > u8.txt
    LC_ALL=en_US.UTF-8
    for o in '-c 2' '-c 3' '-c 4' '-c 7'; do
        same_out "head $o u8.txt" "cmd.head $o u8.txt"
    done
    unset LC_ALL
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 100 'cmd.head --var v -n 3 nl.txt'
}
