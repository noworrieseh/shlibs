# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.path.realpath

phys() { (cd "$1" && pwd -P); }

test_directory() {
    mkdir d
    fs.path.realpath d r
    assert_eq "$(phys d)" "$r"
}

test_file_and_bare_name() {
    mkdir d; : > d/f.txt; : > g.txt
    fs.path.realpath d/f.txt r;  assert_eq "$(phys d)/f.txt" "$r" "d/f.txt"
    fs.path.realpath g.txt r;    assert_eq "$(phys .)/g.txt" "$r" "g.txt"
}

test_symlinked_directory() {
    mkdir real; ln -s real link
    fs.path.realpath link r;     assert_eq "$(phys real)" "$r" "link"
    fs.path.realpath link/ r;    assert_eq "$(phys real)" "$r" "link/"
}

test_symlinked_file_chain() {
    mkdir real; : > real/f; ln -s real/f l1; ln -s l1 l2
    fs.path.realpath l2 r
    assert_eq "$(phys real)/f" "$r"
}

test_relative_link_target_is_taken_from_the_links_directory() {
    mkdir -p a/b; : > a/f; ln -s ../f a/b/lnk
    fs.path.realpath a/b/lnk r
    assert_eq "$(phys a)/f" "$r"
}

test_missing_last_component() {
    mkdir d
    fs.path.realpath d/new.txt r
    assert_eq "$(phys d)/new.txt" "$r"
}

test_missing_directory() {
    assert_rc 1 "fs.path.realpath nosuchdir/x"
}

test_symlink_loop() {
    ln -s loop1 loop2; ln -s loop2 loop1
    assert_rc 1 "fs.path.realpath loop1"
}

test_working_directory_is_kept() {
    mkdir d sub; cd sub
    before=$PWD; old=$OLDPWD
    fs.path.realpath ../d r
    assert_eq "$before" "$PWD"
    assert_eq "$old" "$OLDPWD"
}

test_bad_arguments() {
    assert_rc 1 "fs.path.realpath ''"
    assert_rc 2 "fs.path.realpath . 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    mkdir d
    assert_perf 1000 500 'fs.path.realpath d v'
}
