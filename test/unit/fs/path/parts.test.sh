# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.parts
# import: data.array.get
# import: data.array.length
# import: data.array.join
# import: data.array

parts_are() {
    data.array.isarray P || data.array.global P
    fs.path.parts "$1" P
    data.array.join P '|' r
    assert_eq "$2" "$r" "parts $1"
}

test_parts() {
    parts_are /a//b/ '/|a|b'
    parts_are a/./../c 'a|..|c'
    parts_are 'x y/z w' 'x y|z w'
    parts_are / '/'
    parts_are '*/b' '*|b'
}

test_dot_gives_an_empty_array() {
    data.array.global P
    fs.path.parts . P
    data.array.length P n
    assert_eq 0 "$n"
}

test_existing_array_is_replaced() {
    data.array.global P
    fs.path.parts /a/b/c P
    fs.path.parts x P
    data.array.length P n
    assert_eq 1 "$n"
    data.array.get P 0 r
    assert_eq x "$r"
}

test_bad_arguments() {
    data.array.local P
    assert_rc 1 "fs.path.parts '' P"
    assert_rc 2 "fs.path.parts a NOPE"   # NOPE is not a data.array
    assert_rc 2 "fs.path.parts a 'bad name'"
    assert_rc 2 "fs.path.parts a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global P
    assert_perf 1000 500 'fs.path.parts /usr/local/share P'
}
