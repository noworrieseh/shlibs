# import: file.glob
# import: array.join
# import: array.length

test_matches_sorted() {
    : > b.txt; : > a.txt; : > c.log
    file.glob '*.txt' G
    array.join G '|' r
    assert_eq 'a.txt|b.txt' "$r"
}

test_no_match_gives_empty_array() {
    file.glob '*.none' G
    assert_eq 1 $?
    array.length G n
    assert_eq 0 "$n"
}

test_spaces_in_pattern_and_names() {
    mkdir 'x y'; : > 'x y/a b.txt'
    file.glob 'x y/*.txt' G
    array.join G '|' r
    assert_eq 'x y/a b.txt' "$r"
}

test_literal_existing_path() {
    : > plain
    file.glob plain G
    array.join G '|' r
    assert_eq plain "$r"
}

test_noglob_and_ifs_restored() {
    : > a.txt
    set -f
    IFS=:
    file.glob '*.txt' G
    case $- in *f*) ;; *) fail "set -f was lost" ;; esac
    assert_eq : "$IFS"
    set +f
    unset IFS
    array.join G '|' r
    assert_eq a.txt "$r"
}

test_dot_files_need_a_dot() {
    : > .hidden; : > shown
    file.glob '*' G
    array.join G '|' r
    assert_eq shown "$r"
    file.glob '.h*' G
    array.join G '|' r
    assert_eq .hidden "$r"
}

test_bad_arguments() {
    assert_rc 2 "file.glob '' G"
    assert_rc 2 "file.glob '*' 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > a.txt; : > b.txt; : > c.txt
    assert_perf 1000 200 'file.glob "*.txt" G'
}
