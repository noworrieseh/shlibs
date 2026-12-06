# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.glob
# import: data.array.join
# import: data.array.length
# import: data.array

test_matches_sorted() {
    data.array.global G
    : > b.txt; : > a.txt; : > c.log
    fs.file.glob '*.txt' G
    data.array.join G '|' r
    assert_eq 'a.txt|b.txt' "$r"
}

test_no_match_gives_empty_array() {
    data.array.global G
    fs.file.glob '*.none' G
    assert_eq 1 $?
    data.array.length G n
    assert_eq 0 "$n"
}

test_spaces_in_pattern_and_names() {
    data.array.global G
    mkdir 'x y'; : > 'x y/a b.txt'
    fs.file.glob 'x y/*.txt' G
    data.array.join G '|' r
    assert_eq 'x y/a b.txt' "$r"
}

test_literal_existing_path() {
    data.array.global G
    : > plain
    fs.file.glob plain G
    data.array.join G '|' r
    assert_eq plain "$r"
}

test_noglob_and_ifs_restored() {
    data.array.global G
    : > a.txt
    set -f
    IFS=:
    fs.file.glob '*.txt' G
    case $- in *f*) ;; *) fail "set -f was lost" ;; esac
    assert_eq : "$IFS"
    set +f
    unset IFS
    data.array.join G '|' r
    assert_eq a.txt "$r"
}

test_dot_files_need_a_dot() {
    data.array.global G
    : > .hidden; : > shown
    fs.file.glob '*' G
    data.array.join G '|' r
    assert_eq shown "$r"
    fs.file.glob '.h*' G
    data.array.join G '|' r
    assert_eq .hidden "$r"
}

test_bad_arguments() {
    assert_rc 2 "fs.file.glob '' G"
    assert_rc 2 "fs.file.glob '*' 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global G
    : > a.txt; : > b.txt; : > c.txt
    assert_perf 1000 200 'fs.file.glob "*.txt" G'
}
