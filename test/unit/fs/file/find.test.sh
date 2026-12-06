# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.find
# import: data.array.join
# import: data.array.length
# import: data.array.sort
# import: data.array

setup() {
    mkdir -p t/a/b
    : > t/x.txt; : > t/a/y.txt; : > t/a/b/z.log
    ln -s x.txt t/l
}

sorted() { data.array.isarray F || data.array.global F; fs.file.find "$@" F; data.array.sort F; data.array.join F '|' r; }

test_everything_below() {
    sorted t
    assert_eq 't/a|t/a/b|t/a/b/z.log|t/a/y.txt|t/l|t/x.txt' "$r"
}

test_type_and_name() {
    sorted -t f t;          assert_eq 't/a/b/z.log|t/a/y.txt|t/x.txt' "$r" "-t f"
    sorted -t d t;          assert_eq 't/a|t/a/b' "$r" "-t d"
    sorted -t l t;          assert_eq 't/l' "$r" "-t l"
    sorted -n '*.txt' t;    assert_eq 't/a/y.txt|t/x.txt' "$r" "-n *.txt"
}

test_names_with_spaces() {
    mkdir 's p'; : > 's p/a b'
    sorted 's p'
    assert_eq 's p/a b' "$r"
}

test_empty_result() {
    data.array.global F
    mkdir e
    fs.file.find e F
    data.array.length F n
    assert_eq 0 "$n"
}

test_bad_arguments() {
    data.array.global F
    assert_rc 1 "fs.file.find nosuch F"
    assert_rc 2 "fs.file.find -t x t F"
    assert_rc 2 "fs.file.find t 'bad name'"
}

# ---- performance ------------------------------------------------------------

# one find process
test_perf() {
    data.array.global F
    assert_perf 25000 10 'fs.file.find t F'
}
