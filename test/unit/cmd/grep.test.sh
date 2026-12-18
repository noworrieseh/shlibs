# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.grep
. "$TEST_ROOT/test/unit/cmd/_file_fixtures.sh"

setup() {
    make_fixtures
    printf 'a+b\na(b)\naab\n*star\nend$\nword words\nsword\n\n' > r.txt
}

test_matches_grep() {
    for a in "-F foo" "-F -i foo" "-E 'o+\\.b'" "-E -i 'FOO\\.B'" "-F -n foo" "-F -i -n foo" "-F -c foo" \
             "-F -v foo" "-v -i foo" "-x gamma" "-xF gamma" "-c -v foo" "-n -i '^beta'" "-o -i 'fo*'" \
             "-e Alpha -e gamma" "-m 2 -i foo" "-w foo" "-iw foo" "'^[a-z]'" "-E '(foo|DELTA)\$'"; do
        same_out "grep $a g.txt" "cmd.grep $a g.txt"
    done
}

test_basic_regular_expressions() {
    for p in "'a+b'" "'a(b)'" "'a\\(b\\)'" "'a\\{2\\}b'" "'*star'" "'end\$'" "'^\$'" "'a*b'" "'[(]'"; do
        same_out "grep $p r.txt" "cmd.grep $p r.txt"
    done
}

test_extended_and_fixed() {
    for a in "-E 'a+b'" "-E 'a\\(b\\)'" "-F 'a+b'" "-F '(b)'" "-E 'a{2}b'" "-F ''" "-E ''"; do
        same_out "grep $a r.txt" "cmd.grep $a r.txt"
    done
}

test_several_files() {
    for a in "foo g.txt r.txt" "-h foo g.txt r.txt" "-l a g.txt r.txt" "-L foo g.txt r.txt" "-c a g.txt r.txt" \
             "-H gamma g.txt" "-n -o 'a+' r.txt g.txt"; do
        same_out "grep $a" "cmd.grep $a"
    done
}

test_status() {
    assert_rc 0 'cmd.grep -q foo g.txt'
    assert_rc 1 'cmd.grep -q zzz g.txt'
    assert_rc 1 'cmd.grep -F zzz g.txt'
    assert_rc 2 'cmd.grep foo nosuch 2>/dev/null'
    assert_rc 0 'cmd.grep -q foo nosuch g.txt 2>/dev/null'
    run 'cmd.grep -s foo nosuch'
    assert_eq '' "$ERR"
}

test_var() {
    cmd.grep --var v -i foo g.txt
    assert_eq "$(printf 'Alpha foo\nbeta Foo\nfoo.bar\nDELTA FOO\nX')" "${v}X"
    cmd.grep --var n -c -i foo g.txt
    assert_eq 4 "$n"
}

test_reads_standard_input() {
    same_out "grep -F foo < g.txt" "cmd.grep -F foo < g.txt"
    same_out "grep -H foo < g.txt" "cmd.grep -H foo < g.txt"
}

test_unsupported() {
    for a in "-r foo ." "-A 1 foo g.txt" "--color foo g.txt" "'\\(a\\)\\1' r.txt" "-P foo g.txt" "-ov foo g.txt"; do
        run "cmd.grep $a"
        assert_eq 2 "$RC" "$a"
    done
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=100000; _n=5 ;;    # POSIX sh: regex.match runs awk for each line (for now)
        *) _budget=5000; _n=50 ;;
    esac
    assert_perf "$_budget" "$_n" 'cmd.grep --var v -i foo g.txt'
}

test_perf_fixed() {
    assert_perf 2500 50 'cmd.grep --var v -F foo g.txt'
}
