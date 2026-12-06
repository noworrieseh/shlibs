# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.writelines
# import: fs.file.lines
# import: fs.file.read
# import: data.array.declare
# import: data.array.join
# import: data.array

test_roundtrip() {
    data.array.global B
    data.array.declare A one '' '  three '
    fs.file.writelines f A
    fs.file.read f s
    assert_eq "$(printf 'one\n\n  three \nX')" "${s}X"
    fs.file.lines f B
    data.array.join B '|' r
    assert_eq 'one||  three ' "$r"
}

test_empty_array_empties_the_file() {
    printf 'old\n' > f
    data.array.declare E
    fs.file.writelines f E
    assert_eq 0 "$(wc -c < f | tr -d ' ')"
}

test_failures() {
    data.array.declare A x
    assert_rc 1 "fs.file.writelines /nonexistent/dir/f A"
    assert_rc 2 "fs.file.writelines f 'bad name'"
    assert_rc 2 "fs.file.writelines f"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare A a b c d e
    assert_perf 1000 500 'fs.file.writelines f A'
}
