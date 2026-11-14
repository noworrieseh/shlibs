# import: file.list
# import: array.join
# import: array.length

setup() {
    mkdir d d/sub
    : > d/b.txt; : > d/a.txt; : > d/.hidden; : > 'd/sp ace'
    ln -s a.txt d/link
}

test_names_sorted_without_dot_names() {
    file.list d L
    array.join L '|' r
    assert_eq 'a.txt|b.txt|link|sp ace|sub' "$r"
}

test_all() {
    file.list -a d L
    array.join L '|' r
    assert_eq '.hidden|a.txt|b.txt|link|sp ace|sub' "$r"
}

test_types() {
    file.list -t f d L; array.join L '|' r; assert_eq 'a.txt|b.txt|sp ace' "$r" "-t f"
    file.list -t d d L; array.join L '|' r; assert_eq 'sub' "$r" "-t d"
    file.list -t l d L; array.join L '|' r; assert_eq 'link' "$r" "-t l"
    file.list -a -t f d L; array.join L '|' r; assert_eq '.hidden|a.txt|b.txt|sp ace' "$r" "-a -t f"
}

test_empty_directory() {
    mkdir e
    file.list -a e L
    array.length L n
    assert_eq 0 "$n"
}

test_trailing_slash() {
    file.list d/ L
    array.length L n
    assert_eq 5 "$n"
}

test_bad_arguments() {
    assert_rc 1 "file.list nosuch L"
    assert_rc 1 "file.list d/a.txt L"
    assert_rc 2 "file.list -t x d L"
    assert_rc 2 "file.list -q d L"
    assert_rc 2 "file.list d 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 200 'file.list d L'
}
