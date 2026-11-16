# import: fs.file.list
# import: data.array.join
# import: data.array.length

setup() {
    mkdir d d/sub
    : > d/b.txt; : > d/a.txt; : > d/.hidden; : > 'd/sp ace'
    ln -s a.txt d/link
}

test_names_sorted_without_dot_names() {
    fs.file.list d L
    data.array.join L '|' r
    assert_eq 'a.txt|b.txt|link|sp ace|sub' "$r"
}

test_all() {
    fs.file.list -a d L
    data.array.join L '|' r
    assert_eq '.hidden|a.txt|b.txt|link|sp ace|sub' "$r"
}

test_types() {
    fs.file.list -t f d L; data.array.join L '|' r; assert_eq 'a.txt|b.txt|sp ace' "$r" "-t f"
    fs.file.list -t d d L; data.array.join L '|' r; assert_eq 'sub' "$r" "-t d"
    fs.file.list -t l d L; data.array.join L '|' r; assert_eq 'link' "$r" "-t l"
    fs.file.list -a -t f d L; data.array.join L '|' r; assert_eq '.hidden|a.txt|b.txt|sp ace' "$r" "-a -t f"
}

test_empty_directory() {
    mkdir e
    fs.file.list -a e L
    data.array.length L n
    assert_eq 0 "$n"
}

test_trailing_slash() {
    fs.file.list d/ L
    data.array.length L n
    assert_eq 5 "$n"
}

test_bad_arguments() {
    assert_rc 1 "fs.file.list nosuch L"
    assert_rc 1 "fs.file.list d/a.txt L"
    assert_rc 2 "fs.file.list -t x d L"
    assert_rc 2 "fs.file.list -q d L"
    assert_rc 2 "fs.file.list d 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 2500 200 'fs.file.list d L'
}
