# import: cmd.tail
. "$TEST_ROOT/test/unit/cmd/_file_fixtures.sh"

setup() { make_fixtures; }

test_default_matches_tail() {
    for f in nl.txt nonl.txt empty.txt "'sp ace.txt'"; do
        same_out "tail $f" "cmd.tail $f"
    done
}

test_counts_match_tail() {
    for f in nl.txt nonl.txt "'sp ace.txt'"; do
        for o in '-n 3' -n3 -3 '-n 100' '-n 0' '-n +20' '-n +1' +24 '-c 5' -c5 '-c 100' '-c +40'; do
            same_out "tail $o $f" "cmd.tail $o $f"
        done
    done
}

test_several_files_have_headers() {
    same_out "tail -n 2 nl.txt nonl.txt" "cmd.tail -n 2 nl.txt nonl.txt"
    assert_eq "$(printf '25\nfive')" "$(cmd.tail -q -n 1 nl.txt nonl.txt)"
}

test_var() {
    cmd.tail --var tv -n 2 nl.txt
    assert_eq "$(printf '24\n25\nX')" "${tv}X"
}

test_errors() {
    assert_rc 1 'cmd.tail nosuch.txt 2>/dev/null'
    run 'cmd.tail -f nl.txt'
    assert_eq 2 "$RC"
    assert_contains "$ERR" "not supported"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 50 'cmd.tail --var v -n 3 nl.txt'
}
