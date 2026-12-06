# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.file.copyout

# Sizes around bash's switch to cat (4096), NULs included.
test_byte_for_byte() {
    head -c 70000 /dev/urandom >big
    for n in 0 1 4096 4097 70000; do
        head -c "$n" big >in
        fs.file.copyout in >got; assert_eq 0 $? "$n"
        assert_ok "cmp -s in got" "$n bytes"
    done
    printf '\000a\000\000b\377\000' >in
    fs.file.copyout in >got; assert_ok "cmp -s in got" "NUL bytes"
}
test_to_a_descriptor_and_appended() {
    printf 'one\n' >a; printf 'two' >b
    exec 3>got
    fs.file.copyout a >&3; fs.file.copyout b >&3
    exec 3>&-
    assert_eq "one
two" "$(cat got)"
    fs.file.copyout a >>got
    assert_eq "one
twoone" "$(cat got)"
}
test_a_name_that_starts_with_a_dash() {
    printf 'dash' >./-n
    fs.file.copyout -n >got; assert_eq 0 $?
    assert_eq dash "$(cat got)" "-n is a file, not an option"
}
test_stdin() {
    head -c 5000 /dev/urandom >in
    fs.file.copyout - <in >got; assert_eq 0 $?
    assert_ok "cmp -s in got"
}
test_failures() {
    run 'fs.file.copyout missing'
    assert_eq 1 "$RC" "missing"; assert_eq '' "$OUT"; assert_eq '' "$ERR" "nothing printed"
    mkdir d
    assert_rc 1 'fs.file.copyout d'
}
test_bad() {
    assert_rc 2 'fs.file.copyout'
    assert_rc 2 "fs.file.copyout ''"
    assert_rc 2 'fs.file.copyout a b'
}

test_perf() {
    head -c 100 /dev/urandom >small
    case $TEST_SHELL in
        bash|bash3) _small=2000 ;;   # read -n, no process
        zsh)        _small=1500 ;;   # read -k, no process
        *)          _small=6000 ;;   # sh: one cat on the file
    esac
    assert_perf "$_small" 20 'fs.file.copyout small >got' '100 bytes'
}
